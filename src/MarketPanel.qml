import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "MarketData.js" as MarketData

// Contents of the dropdown. All data and actions live on `market` (the bar widget).
Column {
  id: panel

  required property var market
  required property var strings

  readonly property color foreground: market.contentForeground
  readonly property color muted: Qt.darker(foreground, 1.35)
  property bool editingList: false
  // Space available on screen; the list scrolls when it does not fit.
  property real maxHeight: 0

  // "+1.25% 1M": the change across the graph shown, so the two always agree.
  function changeLabel(points) {
    var change = MarketData.percentChange(points)
    if (change === null) return ""
    return strings.t(market.intraday ? "graph.changeDay" : "graph.changeMonth")
      .arg((change >= 0 ? "+" : "") + market.formatted(change, 2) + "%")
  }

  spacing: Style.space(10)

  Item {
    id: header
    width: parent.width
    height: Math.max(tabs.implicitHeight, daily.implicitHeight)

    Row {
      id: tabs
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(14)

      Repeater {
        model: [panel.strings.t("tabs.stocks"), panel.strings.t("tabs.currencies")]
        delegate: Label {
          required property int index
          required property string modelData
          text: modelData
          color: panel.market.selectedTab === index ? Commons.Color.accent : panel.muted
          font.bold: panel.market.selectedTab === index
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              panel.market.selectedTab = index
              scroller.contentY = 0
            }
          }
        }
      }
    }

    // One switch for every graph on both tabs.
    Row {
      id: daily
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: panel.strings.t("graph.daily")
        color: panel.market.intraday ? panel.foreground : panel.muted
      }
      ToggleSwitch {
        anchors.verticalCenter: parent.verticalCenter
        foreground: panel.foreground
        checked: panel.market.intraday
        onToggled: panel.market.toggleIntraday()
      }
    }
  }

  Rectangle {
    width: parent.width
    height: 1
    color: Qt.darker(panel.foreground, 2.0)
  }

  Flickable {
    id: scroller
    // Header, footer, the two separators and the gaps between all five.
    readonly property real chrome: header.height + footer.height + 2 + panel.spacing * 4

    width: parent.width
    height: panel.maxHeight > 0
      ? Math.min(body.implicitHeight, Math.max(Style.space(120), panel.maxHeight - chrome))
      : body.implicitHeight
    contentHeight: body.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    Column {
      id: body
      width: scroller.width

      // Stocks tab
      Column {
        width: parent.width
        spacing: Style.space(7)
        visible: panel.market.selectedTab === 0

        ReorderColumn {
          id: stockList
          width: parent.width
          visible: !panel.editingList
          count: panel.market.watchlist.length
          onMoved: function (from, to) { panel.market.moveStock(from, to) }

          Repeater {
            model: panel.editingList ? [] : panel.market.watchlist

            delegate: Draggable {
              id: stockRow
              required property string modelData
              required property int index
              readonly property var quote: panel.market.stockQuote(modelData)
              readonly property bool hasPrice: !!quote && !quote.error
              readonly property var points: panel.market.intraday
                ? panel.market.intradaySeries[modelData] || []
                : hasPrice ? quote.history || [] : []

              width: stockList.width
              list: stockList
              position: index

              QuoteRow {
                width: parent.width
                foreground: panel.foreground
                title: MarketData.stockLabel(stockRow.modelData)
                subtitle: stockRow.hasPrice
                  ? stockRow.quote.date +
                    (stockRow.quote.lastKnown ? " · " + panel.strings.t("data.lastKnown") : "") +
                    " · " + stockRow.quote.source
                  : panel.market.stockLoading ? panel.strings.t("data.loading") : panel.strings.t("data.unavailable")
                stale: stockRow.hasPrice && MarketData.quoteStatus(stockRow.quote.date, new Date()).stale
                failed: !stockRow.hasPrice && !panel.market.stockLoading
                value: stockRow.hasPrice
                  ? (panel.market.formatted(stockRow.quote.price, 2) + " " +
                     MarketData.stockCurrency(stockRow.modelData)).trim()
                  : ""
                change: panel.changeLabel(stockRow.points)
                points: stockRow.points
              }
            }
          }
        }

        Label {
          visible: !panel.editingList && panel.market.watchlist.length === 0
          text: panel.strings.t("picker.empty")
          color: panel.muted
        }

        StockPicker {
          width: parent.width
          visible: panel.editingList
          strings: panel.strings
          foreground: panel.foreground
          watchlist: panel.market.watchlist
          onToggled: function (symbol) { panel.market.toggleWatched(symbol) }
        }

        Label {
          visible: !panel.editingList && panel.market.stockError !== ""
          text: panel.market.stockError
          color: Commons.Color.urgent
          wrapMode: Text.Wrap
          width: parent.width
          font.pixelSize: Style.font.caption
        }
        Label {
          visible: !panel.editingList
          text: panel.market.intraday ? panel.strings.t("graph.dailyNote") : panel.strings.t("graph.monthNote")
          color: panel.muted
          wrapMode: Text.Wrap
          width: parent.width
          font.pixelSize: Style.font.caption
        }
      }

      // Currency tab
      Column {
        width: parent.width
        spacing: Style.space(7)
        visible: panel.market.selectedTab === 1

        ReorderColumn {
          id: currencyList
          width: parent.width
          count: panel.market.orderedCurrencyQuotes.length
          onMoved: function (from, to) { panel.market.moveCurrency(from, to) }

          Repeater {
            model: panel.market.orderedCurrencyQuotes

            delegate: Draggable {
              id: currencyRow
              required property var modelData
              required property int index
              readonly property var points: (panel.market.intraday
                ? panel.market.intradaySeries[modelData.code]
                : panel.market.currencyHistory[modelData.code]) || []

              width: currencyList.width
              list: currencyList
              position: index

              QuoteRow {
                width: parent.width
                foreground: panel.foreground
                title: "PLN/" + currencyRow.modelData.code
                subtitle: panel.market.ageLabel(currencyRow.modelData.date)
                stale: MarketData.quoteStatus(currencyRow.modelData.date, new Date()).stale
                value: panel.market.formatted(currencyRow.modelData.value, 4)
                change: panel.changeLabel(currencyRow.points)
                points: currencyRow.points
              }
            }
          }
        }

        Label {
          visible: panel.market.currencyQuotes.length === 0 && panel.market.currencyLoading
          text: panel.strings.t("data.loadingRates")
          color: panel.muted
        }
        Label {
          visible: panel.market.currencyError !== ""
          text: panel.market.currencyError
          color: Commons.Color.urgent
          wrapMode: Text.Wrap
          width: parent.width
          font.pixelSize: Style.font.caption
        }
        Label {
          visible: panel.market.currencyQuotes.length > 0
          text: panel.market.currencyQuotes.length > 0
            ? panel.strings.t("data.rateAsOf")
                .arg(panel.market.currencyQuotes[0].date).arg(panel.market.currencyQuotes[0].source)
            : ""
          color: panel.muted
          wrapMode: Text.Wrap
          width: parent.width
          font.pixelSize: Style.font.caption
        }
        Label {
          text: panel.market.intraday ? panel.strings.t("graph.dailyNote") : panel.strings.t("graph.monthNote")
          color: panel.muted
          wrapMode: Text.Wrap
          width: parent.width
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  Rectangle {
    width: parent.width
    height: 1
    color: Qt.darker(panel.foreground, 2.0)
  }

  Item {
    id: footer
    width: parent.width
    height: refresh.implicitHeight

    Label {
      id: refresh
      anchors.left: parent.left
      text: "󰑐 " + (panel.market.loading ? panel.strings.t("panel.updating") : panel.strings.t("panel.refresh"))
      color: Commons.Color.accent
      MouseArea {
        anchors.fill: parent
        enabled: !panel.market.loading
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.market.refresh()
      }
    }

    // Only the stock list can be edited.
    Label {
      anchors.right: parent.right
      visible: panel.market.selectedTab === 0
      text: panel.editingList ? panel.strings.t("picker.done") : "󰒓 " + panel.strings.t("picker.edit")
      color: Commons.Color.accent
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          panel.editingList = !panel.editingList
          scroller.contentY = 0
        }
      }
    }
  }
}
