import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// A small line graph of `points`, oldest first. Shows a dash until there are two.
// Hovering shows the nearest point's change since the start of the graph, its price,
// and its label (date or time).
Item {
  id: root

  property var points: []
  property var labels: []
  property int decimals: 2
  property bool hoverable: true
  property color lineColor: "white"
  property color foreground: "white"
  readonly property bool drawable: !!points && points.length > 1
  // Space at both ends so the hover dot is not cut off at the first or last point.
  readonly property real sideMargin: Style.space(4)
  readonly property int hoveredIndex: {
    if (!hover.hovered || !drawable || width <= 0) return -1
    var index = Math.round((hover.point.position.x - sideMargin) / (width - 2 * sideMargin) * (points.length - 1))
    return Math.max(0, Math.min(points.length - 1, index))
  }

  // Where each point is drawn.
  readonly property var path: {
    if (!drawable || width <= 0 || height <= 0) return []
    var low = Math.min.apply(null, points)
    var high = Math.max.apply(null, points)
    var inset = 2
    var result = []
    for (var i = 0; i < points.length; i++) {
      // A flat series is drawn through the middle.
      var level = high === low ? 0.5 : (points[i] - low) / (high - low)
      var x = sideMargin + i * (width - 2 * sideMargin) / (points.length - 1)
      result.push(Qt.point(x, inset + (1 - level) * (height - 2 * inset)))
    }
    return result
  }
  readonly property var marker: hoveredIndex >= 0 && hoveredIndex < path.length ? path[hoveredIndex] : null
  readonly property real hoveredChange: marker ? MarketData.percentChange([points[0], points[hoveredIndex]]) : 0

  HoverHandler {
    id: hover
    enabled: root.hoverable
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
      PathPolyline { path: root.path }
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

  Rectangle {
    visible: root.marker !== null
    x: root.marker ? root.marker.x : 0
    width: 1
    height: root.height
    color: root.foreground
    opacity: 0.4
  }

  Rectangle {
    visible: root.marker !== null
    x: root.marker ? root.marker.x - width / 2 : 0
    y: root.marker ? root.marker.y - height / 2 : 0
    width: Style.space(6)
    height: width
    radius: width / 2
    color: root.foreground
  }

  // Sits just above the graph, following the pointer but staying inside the row.
  Rectangle {
    visible: root.marker !== null
    x: root.marker ? Math.max(0, Math.min(root.width - width, root.marker.x - width / 2)) : 0
    y: -height - 2
    width: readout.implicitWidth + Style.space(16)
    height: readout.implicitHeight + Style.space(8)
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: 1
    border.color: root.foreground

    Row {
      id: readout
      anchors.centerIn: parent

      Label {
        text: (root.hoveredChange >= 0 ? "+" : "") + Commons.I18n.formatNumber(root.hoveredChange, 2) + "%"
        color: root.hoveredChange >= 0 ? Commons.Color.accent : Commons.Color.urgent
        font.bold: true
      }
      Label {
        text: root.hoveredIndex < 0 ? "" :
          " · " + Commons.I18n.formatNumber(root.points[root.hoveredIndex], root.decimals) +
          (root.labels[root.hoveredIndex] ? " · " + root.labels[root.hoveredIndex] : "")
        color: root.foreground
        font.bold: true
      }
    }
  }
}
