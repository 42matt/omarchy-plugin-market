import QtQuick
import qs.Commons
import qs.Commons as Commons

// One instrument, stacked at full width: name and date, then the graph, then
// the price and change, closed by a divider.
Column {
  id: root

  property string title: ""
  property string subtitle: ""
  property string value: ""
  property string change: ""
  property var points: []
  property var labels: []
  property int decimals: 2
  property bool hoverable: true
  property color foreground: "white"
  property bool stale: false
  property bool failed: false

  readonly property color muted: Qt.darker(foreground, 1.35)
  // Green-or-red follows the graph itself: where it ends against where it starts.
  readonly property bool falling: !!points && points.length > 1 && points[points.length - 1] < points[0]

  spacing: Style.space(4)

  Item {
    width: parent.width
    height: name.implicitHeight

    Label {
      id: name
      anchors.left: parent.left
      text: root.title
      color: root.foreground
      font.bold: true
    }
    Label {
      anchors.right: parent.right
      anchors.baseline: name.baseline
      text: root.subtitle
      color: root.stale || root.failed ? Commons.Color.urgent : root.muted
      font.pixelSize: Style.font.caption
    }
  }

  Sparkline {
    width: parent.width
    height: Style.space(32)
    visible: !root.failed
    points: root.points
    labels: root.labels
    decimals: root.decimals
    hoverable: root.hoverable
    foreground: root.foreground
    lineColor: root.falling ? Commons.Color.urgent : Commons.Color.accent
  }

  Item {
    width: parent.width
    height: price.implicitHeight
    visible: root.value !== ""

    Label {
      id: price
      anchors.left: parent.left
      text: root.value
      color: root.foreground
    }
    Label {
      anchors.right: parent.right
      anchors.baseline: price.baseline
      visible: root.change !== ""
      text: root.change
      color: root.change.charAt(0) === "+" ? Commons.Color.accent : Commons.Color.urgent
    }
  }

  Rectangle {
    width: parent.width
    height: 1
    color: root.foreground
    opacity: 0.2
  }
}
