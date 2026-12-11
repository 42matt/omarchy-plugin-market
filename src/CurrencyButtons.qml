import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// One button per currency; the chosen one is outlined.
Row {
  id: root

  property string selected: ""
  property color foreground: "white"
  readonly property real buttonWidth: (width - spacing * (MarketData.CURRENCY_CODES.length - 1))
    / MarketData.CURRENCY_CODES.length

  signal picked(string code)

  spacing: Style.space(4)

  Repeater {
    model: MarketData.CURRENCY_CODES

    delegate: Rectangle {
      id: button
      required property string modelData
      readonly property bool current: modelData === root.selected

      width: root.buttonWidth
      height: label.implicitHeight + Style.space(8)
      radius: Style.cornerRadius
      color: "transparent"
      border.width: 1
      border.color: current ? Commons.Color.accent : Qt.darker(root.foreground, 2.0)

      LinkLabel {
        id: label
        anchors.centerIn: parent
        text: button.modelData
        color: button.current ? Commons.Color.accent : Qt.darker(root.foreground, 1.35)
        font.bold: button.current
        active: !button.current
        onClicked: root.picked(button.modelData)
      }
    }
  }
}
