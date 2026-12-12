import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// How the main currency did against each of the others: a bar to the right if it
// gained, to the left if it lost. Clicking a bar makes that currency the main one.
Column {
  id: root

  property var changes: []
  property color foreground: "white"
  property var formatNumber: null
  // The longest bar fills its half; the others are drawn to the same scale.
  readonly property real largest: changes.reduce(function (most, item) {
    return Math.max(most, Math.abs(item.change))
  }, 0)

  signal picked(string code)

  Repeater {
    model: root.changes

    delegate: Item {
      id: row
      required property var modelData
      readonly property bool gained: modelData.change >= 0

      width: root.width
      height: Style.space(18)

      Rectangle {
        anchors.fill: parent
        color: root.foreground
        opacity: mouse.containsMouse ? 0.08 : 0
        radius: Style.cornerRadius
      }

      Label {
        id: code
        anchors.left: parent.left
        anchors.leftMargin: Style.space(4)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(36)
        text: row.modelData.code
        color: root.foreground
      }

      Item {
        id: track
        anchors.left: code.right
        anchors.right: percent.left
        anchors.leftMargin: Style.space(8)
        anchors.rightMargin: Style.space(8)
        height: parent.height

        Rectangle {
          x: Math.round(track.width / 2)
          width: 1
          height: parent.height
          color: root.foreground
          opacity: 0.4
        }

        Rectangle {
          readonly property real length: root.largest > 0
            ? Math.abs(row.modelData.change) / root.largest * (track.width / 2) : 0

          x: Math.round(track.width / 2) + (row.gained ? 1 : -length)
          anchors.verticalCenter: parent.verticalCenter
          width: length
          height: Style.space(10)
          color: row.gained ? MarketData.UP_COLOR : MarketData.DOWN_COLOR
        }
      }

      Label {
        id: percent
        anchors.right: parent.right
        anchors.rightMargin: Style.space(4)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(64)
        horizontalAlignment: Text.AlignRight
        text: (row.gained ? "+" : "") + root.formatNumber(row.modelData.change, 2) + "%"
        color: row.gained ? MarketData.UP_COLOR : MarketData.DOWN_COLOR
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(row.modelData.code)
      }
    }
  }
}
