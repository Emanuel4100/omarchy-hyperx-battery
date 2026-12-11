import QtQuick
import QtQuick.Shapes
import "MouseShape.js" as MouseShape

// "Trace" style: the mouse outline is the gauge. The charge climbs both
// sides of the shell from the bottom center over a faint track of the full
// outline, so one mark says both "mouse" and "how full".
//
// Colors come from the caller; nothing here reads qs.Commons, so the icon
// also renders in a plain qml6 test scene.
Item {
  id: root

  property real iconHeight: 13
  // 0..1. Animated, so a new reading slides the line instead of jumping.
  property real level: 0
  property color color: "white"
  property color levelColor: color
  // No reading at all: dashed outline, no gauge.
  property bool asleep: false
  // Charging: the gauge breathes.
  property bool pulsing: false

  readonly property real u: iconHeight / 18
  readonly property real stroke: 1.5 * u

  implicitWidth: 12 * u
  implicitHeight: iconHeight

  Behavior on level {
    NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.asleep ? root.color : Qt.alpha(root.color, 0.28)
      strokeWidth: root.stroke
      fillColor: "transparent"
      strokeStyle: root.asleep ? ShapePath.DashLine : ShapePath.SolidLine
      // Dash lengths are in stroke widths; the default square cap would add
      // half a width to each end and close the gaps.
      capStyle: ShapePath.FlatCap
      dashPattern: [1.1, 0.9]

      PathSvg { path: MouseShape.body(root.u, 0, 0) }
    }
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    visible: !root.asleep && root.level > 0.005

    GaugePath { mirrored: false }
    GaugePath { mirrored: true }

    SequentialAnimation on opacity {
      running: root.pulsing
      loops: Animation.Infinite
      alwaysRunToEnd: true
      NumberAnimation { to: 0.45; duration: 900; easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
    }
  }

  // Scroll wheel.
  Rectangle {
    x: 5.2 * root.u
    y: 3.6 * root.u
    width: 1.6 * root.u
    height: 3 * root.u
    radius: width / 2
    color: root.color
  }

  component GaugePath: ShapePath {
    id: gauge
    property bool mirrored: false

    strokeColor: root.levelColor
    strokeWidth: root.stroke
    fillColor: "transparent"
    capStyle: ShapePath.RoundCap
    trim.end: root.level

    PathSvg { path: MouseShape.half(gauge.mirrored, root.u, 0, 0) }
  }
}
