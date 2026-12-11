import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// What can be shown on a tab, with a star each: indexes and ETFs, or commodities.
Column {
  id: root

  property string group: "market"
  property var watchlist: []
  property var strings: null
  property color foreground: "white"
  readonly property bool full: watchlist.length >= MarketData.MAX_WATCHED

  signal toggled(string symbol)

  spacing: Style.space(2)

  Label {
    text: (root.full ? root.strings.t("picker.full") : root.strings.t("picker.count"))
      .arg(root.watchlist.length).arg(MarketData.MAX_WATCHED)
    color: Qt.darker(root.foreground, 1.35)
    font.pixelSize: Style.font.caption
  }

  Repeater {
    model: root.group === "commodity" ? ["commodity"] : ["index", "etf"]

    delegate: Column {
      id: section
      required property string modelData

      width: root.width
      spacing: root.spacing
      topPadding: Style.space(6)

      Label {
        text: root.strings.t("picker." + section.modelData)
        color: root.foreground
        font.bold: true
      }

      Repeater {
        model: MarketData.STOCK_CATALOG.filter(function (stock) { return stock.type === section.modelData })

        delegate: Item {
          id: entry
          required property var modelData
          readonly property bool starred: root.watchlist.indexOf(modelData.symbol) !== -1
          readonly property bool available: starred || !root.full

          width: section.width
          height: Style.space(20)
          opacity: available ? 1 : 0.4

          Rectangle {
            anchors.fill: parent
            color: root.foreground
            opacity: mouse.containsMouse && entry.available ? 0.08 : 0
            radius: Style.cornerRadius
          }

          Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(8)

            Label {
              width: Style.space(16)
              text: entry.starred ? "★" : "☆"
              color: entry.starred ? Commons.Color.accent : root.foreground
            }
            Label {
              width: Style.space(100)
              text: MarketData.stockLabel(entry.modelData.symbol)
              color: root.foreground
            }
            Label {
              anchors.verticalCenter: parent.verticalCenter
              text: entry.modelData.name
              color: Qt.darker(root.foreground, 1.35)
              font.pixelSize: Style.font.caption
            }
          }

          MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: entry.available
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(entry.modelData.symbol)
          }
        }
      }
    }
  }
}
