import QtQuick
import QtQuick.Shapes
import qs.Commons

// A small line graph of `points`, oldest first. Shows a dash until there are two.
Item {
  id: root

  property var points: []
  property color lineColor: "white"
  readonly property bool drawable: !!points && points.length > 1

  function path() {
    if (!drawable || width <= 0 || height <= 0) return []
    var low = Math.min.apply(null, points)
    var high = Math.max.apply(null, points)
    var inset = 2
    var result = []
    for (var i = 0; i < points.length; i++) {
      // A flat series is drawn through the middle.
      var level = high === low ? 0.5 : (points[i] - low) / (high - low)
      result.push(Qt.point(i * width / (points.length - 1), inset + (1 - level) * (height - 2 * inset)))
    }
    return result
  }

  Shape {
    anchors.fill: parent
    visible: root.drawable
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.lineColor
      strokeWidth: 1.5
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      capStyle: ShapePath.RoundCap
      PathPolyline { path: root.path() }
    }
  }

  Label {
    anchors.centerIn: parent
    visible: !root.drawable
    text: "—"
    color: root.lineColor
    opacity: 0.4
    font.pixelSize: Style.font.caption
  }
}
