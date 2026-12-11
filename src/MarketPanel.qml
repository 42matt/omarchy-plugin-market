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

  spacing: Style.space(10)

  Item {
    width: parent.width
    height: title.implicitHeight

    Label {
      id: title
      anchors.left: parent.left
      text: panel.strings.t("panel.title")
      color: panel.foreground
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }

    Label {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: panel.market.loading ? panel.strings.t("panel.updating") : panel.strings.t("panel.refresh")
      color: panel.foreground
      MouseArea {
        anchors.fill: parent
        enabled: !panel.market.loading
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.market.refresh()
      }
    }
  }

  Item {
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
            onClicked: panel.market.selectedTab = index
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

  // Stocks tab
  Column {
    width: parent.width
    spacing: Style.space(7)
    visible: panel.market.selectedTab === 0

    Repeater {
      model: panel.editingList ? [] : panel.market.watchlist

      delegate: QuoteRow {
        required property string modelData
        readonly property var quote: panel.market.stockQuote(modelData)
        readonly property bool hasPrice: !!quote && !quote.error

        width: parent.width
        foreground: panel.foreground
        title: MarketData.stockLabel(modelData)
        subtitle: hasPrice
          ? quote.date +
            (quote.lastKnown ? " · " + panel.strings.t("data.lastKnown") : "") + " · " + quote.source
          : panel.market.stockLoading ? panel.strings.t("data.loading") : panel.strings.t("data.unavailable")
        stale: hasPrice && MarketData.quoteStatus(quote.date, new Date()).stale
        failed: !hasPrice && !panel.market.stockLoading
        value: hasPrice
          ? (panel.market.formatted(quote.price, 2) + " " + MarketData.stockCurrency(modelData)).trim() : ""
        change: hasPrice && typeof quote.changePct === "number"
          ? (quote.changePct >= 0 ? "+" : "") + panel.market.formatted(quote.changePct, 2) + "%" : ""
        points: panel.market.intraday
          ? panel.market.intradaySeries[modelData] || []
          : hasPrice ? quote.history || [] : []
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
      text: panel.editingList ? panel.strings.t("picker.done") : panel.strings.t("picker.edit")
      color: Commons.Color.accent
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.editingList = !panel.editingList
      }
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

    Repeater {
      model: panel.market.currencyQuotes

      delegate: QuoteRow {
        required property var modelData

        width: parent.width
        foreground: panel.foreground
        title: "1 PLN → " + modelData.code
        subtitle: panel.market.ageLabel(modelData.date)
        stale: MarketData.quoteStatus(modelData.date, new Date()).stale
        value: panel.market.formatted(modelData.value, 4)
        points: (panel.market.intraday
          ? panel.market.intradaySeries[modelData.code]
          : panel.market.currencyHistory[modelData.code]) || []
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
