import QtQuick
import QtQuick.Shapes
import "MouseShape.js" as MouseShape

// "Chip" style: a rounded pill that fills like a phone battery, with the
// mouse and the percentage printed inside. The content is drawn twice, once
// over the empty track and once over the fill in `knockoutColor`, each copy
// clipped to its side of the fill edge, so it stays readable at any level.
//
// Laid out on a 30 x 14 grid. Like TraceIcon, colors come from the caller.
Item {
  id: root

  property real iconHeight: 13
  // 0..1. Animated, so a new reading slides the fill instead of jumping.
  property real level: 0
  property string label: ""
  property string fontFamily: "monospace"
  property color color: "white"
  property color levelColor: color
  property color knockoutColor: "black"
  // No reading at all: dashed outline, no fill.
  property bool asleep: false
  // Charging: the fill breathes.
  property bool pulsing: false

  readonly property real u: iconHeight / 14
  readonly property real fillWidth: asleep ? 0 : width * level

  implicitWidth: 30 * u
  implicitHeight: iconHeight

  Behavior on level {
    NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
  }

  Rectangle {
    anchors.fill: parent
    visible: !root.asleep
    radius: height / 2
    color: Qt.alpha(root.color, 0.16)
  }

  Shape {
    anchors.fill: parent
    visible: root.asleep
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.1 * root.u
      fillColor: "transparent"
      strokeStyle: ShapePath.DashLine
      capStyle: ShapePath.FlatCap
      dashPattern: [1.5, 1.2]

      PathRectangle {
        x: 0.6 * root.u
        y: 0.6 * root.u
        width: root.width - 1.2 * root.u
        height: root.height - 1.2 * root.u
        radius: height / 2
      }
    }
  }

  // The fill keeps the pill's rounded left end; the clip gives it a straight
  // leading edge.
  Item {
    width: root.fillWidth
    height: root.height
    clip: true

    Rectangle {
      width: root.width
      height: root.height
      radius: height / 2
      color: root.levelColor

      SequentialAnimation on opacity {
        running: root.pulsing
        loops: Animation.Infinite
        alwaysRunToEnd: true
        NumberAnimation { to: 0.45; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
      }
    }
  }

  Item {
    x: root.fillWidth
    width: root.width - root.fillWidth
    height: root.height
    clip: true

    ChipContent { x: -root.fillWidth; tint: root.color }
  }

  Item {
    width: root.fillWidth
    height: root.height
    clip: true
    visible: !root.asleep

    ChipContent { tint: root.knockoutColor }
  }

  component ChipContent: Item {
    id: content
    property color tint

    width: root.width
    height: root.height

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        fillColor: content.tint
        strokeColor: "transparent"
        fillRule: ShapePath.OddEvenFill

        PathSvg {
          path: MouseShape.body(0.46 * root.u, 3.2 * root.u, 2.86 * root.u) +
            MouseShape.slot(0.46 * root.u, 3.2 * root.u, 2.86 * root.u)
        }
      }
    }

    // Centered on x = 18.8 of the grid, clear of the mouse on the left and
    // the rounded end on the right; wide enough for "100".
    Text {
      x: 10.6 * root.u
      width: 16.4 * root.u
      height: parent.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      textFormat: Text.PlainText
      text: root.label
      color: content.tint
      font.family: root.fontFamily
      font.pixelSize: 8.6 * root.u
      font.bold: true
      // Same as the bar's own labels; the default renderer drew colored
      // subpixel fringes on the knocked-out half.
      renderType: Text.NativeRendering
    }
  }
}
