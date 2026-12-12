import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// Contents of the dropdown. All data and actions live on `market` (the bar widget).
Column {
  id: panel

  required property var market
  required property var strings

  readonly property color foreground: market.contentForeground
  readonly property color muted: Qt.darker(foreground, 1.35)
  property bool editingList: false
  // The symbol or pair ("PLN/EUR") shown as a large graph, or "" for the lists.
  property string detailId: ""
  // Tabs: 0 Market, 1 Currencies, 2 Commodities. Market and Commodities share one view.
  readonly property bool showsCurrencies: market.selectedTab === 1
  readonly property bool showsClocks: market.selectedTab === 3
  readonly property string group: market.selectedTab === 2 ? "commodity" : "market"
  readonly property var symbols: market.listFor(group)
  // Space available on screen; the list scrolls when it does not fit.
  property real maxHeight: 0

  // "+1.25% 1M": the change across the graph shown, so the two always agree.
  // What the hover box calls each point of a latest-day graph, in local time.
  function timeLabels(times) {
    var locale = Qt.locale(Commons.I18n.formatLocale)
    return (times || []).map(function (time) {
      return time === null ? strings.t("graph.previousClose")
        : new Date(time * 1000).toLocaleString(locale, "d MMM HH:mm")
    })
  }

  function openDetail(id) {
    detailView.range = market.intraday ? "1D" : "1M"
    detailId = id
    detailView.load()
    scroller.contentY = 0
  }

  function changeLabel(points) {
    var change = MarketData.percentChange(points)
    if (change === null) return ""
    return strings.t(market.intraday ? "graph.changeDay" : "graph.changeMonth")
      .arg((change >= 0 ? "+" : "") + market.formatted(change, 2) + "%")
  }

  spacing: Style.space(10)

  // How old the oldest data on this tab is, or that downloads are paused.
  function statusText() {
    if (market.blockedMinutes > 0) return strings.t("status.blocked").arg(market.blockedMinutes)
    var keys = showsCurrencies ? ["rates"]
      : showsClocks ? MarketData.EXCHANGES.map(function (exchange) { return "day:" + exchange.symbol })
      : symbols.map(function (symbol) { return "quote:" + symbol })
    var times = keys.map(function (key) { return market.fetchedAt[key] })
      .filter(function (time) { return time !== undefined })
    if (times.length === 0) return ""
    var minutes = Math.floor((market.now - Math.min.apply(null, times)) / 60000)
    return minutes < 1 ? strings.t("status.justNow") : strings.t("status.minutesAgo").arg(minutes)
  }

  // Opening the popup or switching tabs always shows the data, not the edit list.
  function showData() {
    editingList = false
    detailId = ""
    scroller.contentY = 0
  }

  Connections {
    target: panel.market
    function onPopupOpenChanged() { if (panel.market.popupOpen) panel.showData() }
    function onSelectedTabChanged() { panel.showData() }
  }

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
        // In display order; `tab` is the number the rest of the widget uses.
        // Clocks comes first and is just an icon.
        model: [
          { tab: 3, text: "󰥔" },
          { tab: 0, text: panel.strings.t("tabs.stocks") },
          { tab: 1, text: panel.strings.t("tabs.currencies") },
          { tab: 2, text: panel.strings.t("tabs.commodities") }
        ]
        delegate: LinkLabel {
          required property var modelData
          readonly property bool current: panel.market.selectedTab === modelData.tab
          text: modelData.text
          color: current ? Commons.Color.accent : panel.muted
          font.bold: current
          // The open tab is not a link to itself.
          active: !current
          onClicked: panel.market.selectedTab = modelData.tab
        }
      }
    }

    // One switch for every graph on both tabs.
    Row {
      id: daily
      anchors.right: parent.right
      visible: !panel.showsClocks
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      LinkLabel {
        anchors.verticalCenter: parent.verticalCenter
        text: panel.strings.t("graph.daily")
        color: panel.muted
        highlighted: dailySwitch.containsMouse
        onClicked: panel.market.toggleIntraday()
      }
      Switch {
        id: dailySwitch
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
      // Room for the hover box above the first graph, which would otherwise be clipped.
      topPadding: Style.space(10)

      DetailView {
        id: detailView
        width: parent.width
        visible: panel.detailId !== ""
        itemId: panel.detailId
        market: panel.market
        strings: panel.strings
        foreground: panel.foreground
        onClosed: panel.detailId = ""
      }

      // Market and Commodities tabs
      Column {
        width: parent.width
        spacing: Style.space(7)
        visible: !panel.showsCurrencies && !panel.showsClocks && panel.detailId === ""

        ReorderColumn {
          id: stockList
          width: parent.width
          visible: !panel.editingList
          count: panel.symbols.length
          onMoved: function (from, to) { panel.market.moveSymbol(panel.group, from, to) }

          Repeater {
            model: panel.editingList ? [] : panel.symbols

            delegate: Draggable {
              id: stockRow
              required property string modelData
              required property int index
              readonly property var quote: panel.market.stockQuote(modelData)
              readonly property bool hasPrice: !!quote && !quote.error
              readonly property var day: panel.market.intradaySeries[modelData]
              readonly property var points: panel.market.intraday
                ? (day ? day.points : [])
                : hasPrice ? quote.history || [] : []
              readonly property var labels: panel.market.intraday
                ? panel.timeLabels(day ? day.times : [])
                : hasPrice ? MarketData.displayDates(quote.historyDates) : []

              width: stockList.width
              list: stockList
              position: index
              onClicked: panel.openDetail(stockRow.modelData)

              QuoteRow {
                width: parent.width
                foreground: panel.foreground
                title: MarketData.stockLabel(stockRow.modelData)
                subtitle: stockRow.hasPrice
                  ? MarketData.displayDate(stockRow.quote.date) +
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
                labels: stockRow.labels
                decimals: 2
                hoverable: !stockRow.dragged
              }
            }
          }
        }

        Label {
          visible: !panel.editingList && panel.symbols.length === 0
          text: panel.strings.t("picker.empty")
          color: panel.muted
        }

        StockPicker {
          width: parent.width
          visible: panel.editingList
          strings: panel.strings
          foreground: panel.foreground
          group: panel.group
          watchlist: panel.symbols
          onToggled: function (symbol) { panel.market.toggleWatched(symbol) }
        }

        Label {
          // While paused, the footer already says why nothing new arrived.
          visible: !panel.editingList && panel.market.stockError !== "" && panel.market.blockedMinutes === 0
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

      ClockView {
        width: parent.width
        visible: panel.showsClocks
        market: panel.market
        strings: panel.strings
        foreground: panel.foreground
      }

      // Currency tab
      Column {
        width: parent.width
        spacing: Style.space(7)
        visible: panel.showsCurrencies && panel.detailId === ""

        Label {
          text: panel.strings.t("currency.main")
          color: panel.foreground
          font.bold: true
        }
        CurrencyButtons {
          width: parent.width
          selected: panel.market.baseCurrency
          foreground: panel.foreground
          onPicked: function (code) { panel.market.setBaseCurrency(code) }
        }

        Rectangle {
          width: parent.width
          height: 1
          color: panel.foreground
          opacity: 0.2
        }

        Label {
          text: panel.strings.t(panel.market.intraday ? "comparison.titleDay" : "comparison.titleMonth")
            .arg(panel.market.baseCurrency)
          color: panel.foreground
          font.bold: true
        }
        ComparisonChart {
          width: parent.width
          changes: panel.market.comparison
          foreground: panel.foreground
          formatNumber: panel.market.formatted
          onPicked: function (code) { panel.market.setBaseCurrency(code) }
        }
        Label {
          text: panel.market.comparison.length > 0
            ? panel.strings.t("comparison.note").arg(panel.market.baseCurrency)
            : panel.strings.t("data.loading")
          color: panel.muted
          wrapMode: Text.Wrap
          width: parent.width
          font.pixelSize: Style.font.caption
        }

        Rectangle {
          width: parent.width
          height: 1
          color: panel.foreground
          opacity: 0.2
        }

        ReorderColumn {
          id: currencyList
          width: parent.width
          count: panel.market.pairCurrencies.length
          onMoved: function (from, to) { panel.market.moveCurrency(from, to) }

          Repeater {
            model: panel.market.pairCurrencies

            delegate: Draggable {
              id: currencyRow
              required property string modelData
              required property int index
              readonly property string base: panel.market.baseCurrency
              readonly property real rate: panel.market.ratesPerPln[modelData] / panel.market.ratesPerPln[base]
              readonly property string date: panel.market.currencyQuotes[0].date
              readonly property var day: panel.market.intraday
                ? MarketData.crossIntraday(panel.market.intradaySeries, base, modelData) : null
              readonly property var month: MarketData.crossHistory(panel.market.currencyHistory, base, modelData)
              readonly property var points: panel.market.intraday ? (day ? day.points : []) : month.points
              readonly property var labels: panel.market.intraday
                ? panel.timeLabels(day ? day.times : []) : MarketData.displayDates(month.dates)

              width: currencyList.width
              list: currencyList
              position: index
              onClicked: panel.openDetail(currencyRow.base + "/" + currencyRow.modelData)

              QuoteRow {
                width: parent.width
                foreground: panel.foreground
                title: currencyRow.base + "/" + currencyRow.modelData
                subtitle: panel.market.ageLabel(currencyRow.date)
                stale: MarketData.quoteStatus(currencyRow.date, new Date()).stale
                value: panel.market.formatted(currencyRow.rate, MarketData.rateDecimals(currencyRow.rate))
                change: panel.changeLabel(currencyRow.points)
                points: currencyRow.points
                labels: currencyRow.labels
                decimals: MarketData.rateDecimals(currencyRow.rate)
                hoverable: !currencyRow.dragged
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
          visible: panel.market.currencyError !== "" && panel.market.blockedMinutes === 0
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
                .arg(MarketData.displayDate(panel.market.currencyQuotes[0].date)).arg(panel.market.currencyQuotes[0].source)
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

    LinkLabel {
      id: refresh
      anchors.left: parent.left
      visible: !panel.editingList
      text: "󰑐 " + (panel.market.loading ? panel.strings.t("panel.updating") : panel.strings.t("panel.refresh"))
      color: Commons.Color.accent
      active: panel.market.canRefresh
      onClicked: panel.market.forceRefresh()
    }

    Label {
      anchors.left: refresh.right
      anchors.leftMargin: Style.space(10)
      anchors.baseline: refresh.baseline
      visible: !panel.editingList
      text: panel.statusText()
      color: panel.market.blockedMinutes > 0 ? Commons.Color.urgent : panel.muted
      font.pixelSize: Style.font.caption
    }

    // Only the stock list can be edited.
    LinkLabel {
      anchors.right: parent.right
      visible: !panel.showsCurrencies && !panel.showsClocks && panel.detailId === ""
      text: panel.editingList ? panel.strings.t("picker.done") : "󰒓 " + panel.strings.t("picker.edit")
      color: Commons.Color.accent
      onClicked: {
        panel.editingList = !panel.editingList
        scroller.contentY = 0
      }
    }
  }
}
