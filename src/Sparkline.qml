import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// A small graph of `points`, oldest first. It is green where the value is above the
// first point and red where it is below. Shows a dash until there are two points.
// Hovering shows the nearest point's change since the start of the graph, its price,
// and its label (date or time).
Item {
  id: root

  property var points: []
  property var labels: []
  property int decimals: 2
  property bool hoverable: true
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
  // The height of the first point, which splits green from red.
  readonly property real startY: path.length > 0 ? path[0].y : 0
  // The line closed along the baseline, for the shading between them.
  readonly property var area: path.length === 0 ? [] : [Qt.point(path[0].x, startY)]
    .concat(path, [Qt.point(path[path.length - 1].x, startY), Qt.point(path[0].x, startY)])
  readonly property var marker: hoveredIndex >= 0 && hoveredIndex < path.length ? path[hoveredIndex] : null
  readonly property real hoveredChange: marker ? MarketData.percentChange([points[0], points[hoveredIndex]]) : 0

  HoverHandler {
    id: hover
    enabled: root.hoverable
  }

  // The same graph drawn twice: green clipped to above the baseline, red to below.
  Repeater {
    model: 2

    delegate: Item {
      id: half
      required property int index
      readonly property bool above: index === 0
      readonly property color tone: above ? Commons.Color.accent : Commons.Color.urgent

      y: above ? 0 : root.startY
      width: root.width
      height: above ? root.startY : root.height - root.startY
      visible: root.drawable
      clip: true

      Shape {
        y: -half.y
        width: root.width
        height: root.height
        preferredRendererType: Shape.CurveRenderer

        // Shading, strongest far from the baseline.
        ShapePath {
          strokeColor: "transparent"
          fillGradient: LinearGradient {
            x1: 0
            x2: 0
            y1: half.above ? 0 : root.height
            y2: root.startY
            GradientStop { position: 0; color: Qt.alpha(half.tone, 0.55) }
            GradientStop { position: 1; color: Qt.alpha(half.tone, 0.08) }
          }
          PathPolyline { path: root.area }
        }

        ShapePath {
          strokeColor: half.tone
          strokeWidth: 1.5
          fillColor: "transparent"
          joinStyle: ShapePath.RoundJoin
          capStyle: ShapePath.RoundCap
          PathPolyline { path: root.path }
        }
      }
    }
  }

  // The starting value.
  Rectangle {
    visible: root.drawable
    x: root.sideMargin
    y: Math.round(root.startY)
    width: root.width - 2 * root.sideMargin
    height: 1
    color: root.foreground
    opacity: 0.2
  }

  Label {
    anchors.centerIn: parent
    visible: !root.drawable
    text: "—"
    color: root.foreground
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
