import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// HyperX Pulsefire Haste 2 Wireless mouse battery indicator.
//
// Reads the JSON state file written by hyperx-mouse-battery-daemon (see the
// daemon/ directory in this plugin's source project) rather than polling the
// mouse itself: the daemon already owns the HID request/response protocol,
// last-known-value caching, and staleness detection, so the widget's only
// job is to render whatever it last wrote.
BarWidget {
  id: root
  moduleName: "emanuel.hyperx-battery"

  readonly property string statePath: (Quickshell.env("XDG_RUNTIME_DIR") || "") + "/hyperx-mouse-battery.json"
  readonly property int lowBatteryThreshold: Math.max(0, Math.round(Number(root.setting("lowBatteryThreshold", 20)) || 0))
  readonly property string iconStyle: String(root.setting("iconStyle", "Trace"))
  readonly property string showPercent: String(root.setting("showPercent", "Always"))

  property bool ok: false
  property int percent: -1
  property bool charging: false
  property bool stale: false
  property string managerError: ""
  property int updatedAt: 0
  property bool lowNotified: false
  // The daemon's own "stale" flag only covers a failed poll with a cached
  // value on hand. If the daemon itself stops writing (crashed, service
  // disabled), the JSON goes silent instead — catch that by age since
  // nothing in the file can flag its own absence.
  property bool daemonSilent: false

  // Nothing to draw a level from: no reading yet, or the daemon went quiet.
  // Both icons show a dashed outline instead.
  readonly property bool asleep: !root.ok || root.percent < 0 || root.daemonSilent
  readonly property bool low: !root.asleep && !root.stale && !root.charging &&
    root.lowBatteryThreshold > 0 && root.percent <= root.lowBatteryThreshold
  readonly property bool pulsing: root.charging && !root.asleep && !root.stale

  // Theme roles only (text, muted, alert, accent): some themes map their
  // "red" and "green" keys to other hues, so a fixed "good" green would lie.
  readonly property color foregroundColor: root.bar ? root.bar.barForeground : Color.foreground
  readonly property color lineColor: (root.asleep || root.stale) ? Color.muted : (root.low ? Color.urgent : root.foregroundColor)
  readonly property color levelColor: root.pulsing ? Color.accent : root.lineColor
  // Opaque even over a translucent bar, or the Chip's content would tint
  // with the fill under it.
  readonly property color knockoutColor: Qt.alpha(root.bar ? root.bar.background : Color.bar.background, 1)

  // A touch under the bar's icon canvas: the mouse is tall and narrow, so at
  // full canvas height it reads larger than its square neighbours.
  readonly property real iconHeight: Style.bar.iconCanvas * 0.8125
  readonly property real labelGap: Style.spaceReal(4)

  // Chip carries the number inside the pill; vertical bars have no room for it.
  readonly property bool labelShown: {
    if (root.iconStyle === "Chip" || root.asleep || button.vertical) return false
    if (root.showPercent === "Never") return false
    if (root.showPercent === "On hover") return button.tooltipHovered
    if (root.showPercent === "When low") return root.low
    return true
  }

  function tooltip() {
    if (root.daemonSilent)
      return "HyperX mouse — daemon not responding (systemctl --user status hyperx-mouse-battery.service)"
    if (root.managerError.length > 0)
      return root.managerError
    if (!root.ok)
      return "HyperX mouse — waiting for the battery daemon…"
    var parts = [root.percent + "%"]
    if (root.charging) parts.push("charging")
    else if (root.stale) parts.push("last known reading")
    return "HyperX mouse — " + parts.join(", ")
  }

  function resetState() {
    root.ok = false
    root.percent = -1
    root.charging = false
    root.stale = false
    root.managerError = ""
    root.lowNotified = false
  }

  function recomputeDaemonSilent() {
    root.daemonSilent = root.updatedAt > 0 && (Date.now() / 1000 - root.updatedAt) > 90
  }

  function parseState(content) {
    try {
      var d = JSON.parse(String(content || ""))
      if (!d || typeof d !== "object") {
        root.resetState()
        return
      }
      root.ok = d.ok === true
      root.percent = (typeof d.percent === "number") ? Math.max(0, Math.min(100, Math.round(d.percent))) : -1
      root.charging = d.charging === true
      root.stale = d.stale === true
      root.managerError = typeof d.manager_error === "string" ? d.manager_error : ""
      root.updatedAt = typeof d.updated === "number" ? d.updated : root.updatedAt
      root.recomputeDaemonSilent()
      root.maybeNotifyLowBattery()
    } catch (e) {
      root.resetState()
    }
  }

  function maybeNotifyLowBattery() {
    if (root.lowBatteryThreshold <= 0 || !root.ok || root.stale || root.charging || root.percent < 0) {
      root.lowNotified = false
      return
    }
    if (root.percent > root.lowBatteryThreshold) {
      root.lowNotified = false
      return
    }
    if (root.lowNotified) return
    root.lowNotified = true
    Quickshell.execDetached([
      "notify-send", "-u", "critical", "-a", "HyperX Mouse Battery",
      "Mouse battery low", root.percent + "% remaining. Charge it or switch to USB."
    ])
  }

  FileView {
    id: stateFile
    path: root.statePath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.parseState(text())
    onLoadFailed: root.resetState()
  }

  // Belt-and-suspenders against a missed inotify event: the daemon replaces
  // the file with an atomic rename on every write, which can occasionally
  // outrun a file watch. Re-read on the daemon's own poll cadence so the bar
  // can never get stuck on a stale read indefinitely.
  Timer {
    interval: 15000
    running: true
    repeat: true
    onTriggered: stateFile.reload()
  }

  // Recomputes daemonSilent even when no new JSON has arrived at all.
  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.recomputeDaemonSilent()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Component {
    id: traceIcon

    TraceIcon {
      iconHeight: root.iconHeight
      level: root.asleep ? 0 : root.percent / 100
      color: root.lineColor
      levelColor: root.levelColor
      asleep: root.asleep
      pulsing: root.pulsing
    }
  }

  Component {
    id: chipIcon

    ChipIcon {
      iconHeight: root.iconHeight
      level: root.asleep ? 0 : root.percent / 100
      label: root.asleep ? "–" : String(root.percent)
      fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
      color: root.lineColor
      levelColor: root.levelColor
      knockoutColor: root.knockoutColor
      asleep: root.asleep
      pulsing: root.pulsing
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: vertical ? -1 : content.width + scaledHorizontalMargin * 2
    fixedHeight: vertical ? content.height + scaledVerticalPadding * 2 : -1
    pressable: false
    tooltipText: root.tooltip()

    Row {
      id: content
      anchors.centerIn: parent

      Loader {
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: root.iconStyle === "Chip" ? chipIcon : traceIcon
      }

      // The percentage slides out from behind the icon rather than popping
      // in, since "On hover" toggles it under the pointer.
      Item {
        id: labelSlot
        property real reveal: root.labelShown ? 1 : 0
        Behavior on reveal {
          NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        anchors.verticalCenter: parent.verticalCenter
        width: (percentText.implicitWidth + root.labelGap) * reveal
        height: percentText.implicitHeight
        visible: reveal > 0
        opacity: reveal
        clip: true

        Text {
          id: percentText
          x: root.labelGap
          textFormat: Text.PlainText
          text: root.percent + "%"
          color: root.lineColor
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.bar.iconFont
          renderType: Text.NativeRendering

          Behavior on color {
            enabled: !root.bar || root.bar.foregroundAnimationEnabled
            ColorAnimation { duration: 160 }
          }
        }
      }
    }
  }
}
