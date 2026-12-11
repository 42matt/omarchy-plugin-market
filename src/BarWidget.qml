import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "MarketData.js" as MarketData

BarWidget {
  id: root
  moduleName: "42matt.market"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property var translations: strings

  property bool popupOpen: false
  property int selectedTab: 0
  property var currencyQuotes: []
  property var stockQuotes: []
  // Graph data: currency history by code, and the latest day's series by symbol or currency code.
  property var currencyHistory: ({})
  property var intradaySeries: ({})
  // The symbols being fetched; fixed for one refresh even if the user edits the list.
  property var fetchSymbols: []
  property bool stockRefreshPending: false
  property var pendingStockQuotes: []
  property bool currencyLoading: false
  property bool stockLoading: false
  property string currencyError: ""
  property string stockError: ""
  property int currencyProviderIndex: 0
  property var failedStockProviders: []
  property int stockIndex: 0
  property int stockProviderIndex: 0
  property string activeStockSymbol: ""
  property string activeStockProvider: ""
  property string activeStockUrl: ""
  readonly property color contentForeground: root.bar ? root.bar.foreground : Commons.Color.popups.text
  readonly property bool loading: currencyLoading || stockLoading || fetcher.busy

  // Saved in this widget's entry in shell.json.
  readonly property var watchlist: MarketData.sanitizeWatchlist(setting("watchlist", null))
  readonly property var commodityList: MarketData.sanitizeWatchlist(setting("commodities", null), "commodity")
  // Everything that needs a price, from both tabs.
  readonly property var allSymbols: watchlist.concat(commodityList)
  readonly property bool intraday: setting("intraday", false) === true
  readonly property var currencyOrder: MarketData.sanitizeCurrencyOrder(setting("currencyOrder", null))
  // The currency everything else is compared against.
  readonly property string baseCurrency: MarketData.sanitizeBaseCurrency(setting("baseCurrency", "PLN"))
  readonly property var pairCurrencies: currencyQuotes.length === 0 ? []
    : currencyOrder.filter(function (code) { return code !== baseCurrency })
  // Today's rates per 1 PLN, by code.
  readonly property var ratesPerPln: currencyQuotes.reduce(function (rates, quote) {
    rates[quote.code] = quote.value
    return rates
  }, { PLN: 1 })
  readonly property var comparison: {
    var perPln = {}
    MarketData.CURRENCIES.forEach(function (currency) {
      var day = intradaySeries[currency.code]
      perPln[currency.code] = intraday ? (day ? day.points : null) : currencyHistory[currency.code]
    })
    return MarketData.compareCurrencies(perPln, baseCurrency)
  }
  // Sorted, so that reordering the list does not download everything again.
  readonly property string watchlistKey: allSymbols.slice().sort().join(",")

  onWatchlistKeyChanged: {
    if (!popupOpen) return
    startStockRefresh()
    fetchGraphs()
  }

  function close() { popupOpen = false }

  function openPanel() {
    popupOpen = true
    refresh()
  }

  function refresh() {
    fetchCurrencies()
    startStockRefresh()
    fetchGraphs()
  }

  function saveSetting(name, value) {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    entry[name] = value
    // Applied locally first so the popup changes on the click itself.
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  // `group` is "market" or "commodity"; each has its own saved list.
  function listFor(group) {
    return group === "commodity" ? commodityList : watchlist
  }

  function saveList(group, list) {
    saveSetting(group === "commodity" ? "commodities" : "watchlist", list)
  }

  function toggleWatched(symbol) {
    var group = MarketData.symbolGroup(symbol)
    saveList(group, MarketData.toggleWatched(listFor(group), symbol, group))
  }

  function moveSymbol(group, from, to) {
    saveList(group, MarketData.moveItem(listFor(group), from, to))
  }

  function moveCurrency(from, to) {
    saveSetting("currencyOrder", MarketData.moveCurrency(currencyOrder, baseCurrency, from, to))
  }

  function setBaseCurrency(code) {
    saveSetting("baseCurrency", code)
  }

  function toggleIntraday() {
    saveSetting("intraday", !intraday)
    fetchGraphs()
  }

  // Price history arrives with the prices, so only the rest is fetched here.
  function fetchGraphs() {
    if (!intraday) {
      fetcher.request("history", MarketData.currencyHistoryUrl())
      return
    }
    var ids = allSymbols.concat(MarketData.CURRENCIES.map(function (currency) { return currency.code }))
    for (var i = 0; i < ids.length; i++)
      fetcher.request("day:" + ids[i], MarketData.intradayUrl(ids[i]))
  }

  // A failed download keeps the graph already shown.
  function finishGraphRequest(key, raw) {
    if (key === "history") {
      var history = MarketData.parseCurrencyHistory(raw)
      if (history) currencyHistory = history
      return
    }
    var id = key.slice("day:".length)
    var series = MarketData.parseIntradayResponse(raw, id)
    if (!series) return
    var next = Object.assign({}, intradaySeries)
    next[id] = series
    intradaySeries = next
  }

  function stockQuote(symbol) {
    for (var i = 0; i < stockQuotes.length; i++)
      if (stockQuotes[i].symbol === symbol) return stockQuotes[i]
    return null
  }

  function fetchCurrencies() {
    if (currencyLoading) return
    currencyLoading = true
    currencyProviderIndex = 0
    currencyError = ""
    launchCurrencyProvider()
  }

  function launchCurrencyProvider() {
    if (currencyProviderIndex >= MarketData.CURRENCY_PROVIDERS.length) {
      currencyLoading = false
      currencyError = strings.t("errors.currencyFetch")
      return
    }
    var provider = MarketData.CURRENCY_PROVIDERS[currencyProviderIndex]
    var url = MarketData.currencyUrl(provider)
    if (!MarketData.isAllowedCurrencyUrl(url, provider)) {
      currencyProviderIndex++
      launchCurrencyProvider()
      return
    }
    currencyProcess.command = MarketData.curlCommand(url)
    currencyProcess.running = true
  }

  function finishCurrencyRequest(raw) {
    var provider = MarketData.CURRENCY_PROVIDERS[currencyProviderIndex]
    var url = MarketData.currencyUrl(provider)
    if (!MarketData.isAllowedCurrencyUrl(url, provider)) {
      currencyProviderIndex++
      launchCurrencyProvider()
      return
    }
    var parsed = MarketData.parseCurrencyResponse(raw, provider)
    if (parsed) {
      currencyQuotes = parsed
      currencyError = ""
      currencyLoading = false
      return
    }
    currencyProviderIndex++
    if (currencyProviderIndex < MarketData.CURRENCY_PROVIDERS.length)
      launchCurrencyProvider()
    else {
      currencyLoading = false
      currencyError = strings.t("errors.badCurrencyResponse")
    }
  }

  function startStockRefresh() {
    // Restarting mid-request would mix up the answers, so run again afterwards.
    if (stockLoading) {
      stockRefreshPending = true
      return
    }
    fetchSymbols = allSymbols.slice()
    pendingStockQuotes = []
    failedStockProviders = []
    stockError = ""
    stockIndex = 0
    stockProviderIndex = 0
    stockLoading = true
    fetchNextStock()
  }

  function fetchNextStock() {
    if (stockIndex >= fetchSymbols.length) {
      stockQuotes = mergeStockQuotes(pendingStockQuotes, stockQuotes)
      stockLoading = false
      if (stockRefreshPending) {
        stockRefreshPending = false
        startStockRefresh()
      }
      return
    }
    activeStockSymbol = fetchSymbols[stockIndex]
    var providers = MarketData.stockProviders(activeStockSymbol)
    // Skip a provider that already failed, unless it is the only one for this symbol.
    while (providers.length > 1 && stockProviderIndex < providers.length &&
           failedStockProviders.indexOf(providers[stockProviderIndex]) !== -1)
      stockProviderIndex++
    if (stockProviderIndex >= providers.length) {
      stockError = strings.t("errors.noStockData").arg(MarketData.stockLabel(activeStockSymbol))
      pendingStockQuotes = pendingStockQuotes.concat([{ symbol: activeStockSymbol, error: true }])
      stockIndex++
      stockProviderIndex = 0
      fetchNextStock()
      return
    }
    activeStockProvider = providers[stockProviderIndex]
    activeStockUrl = MarketData.requestUrl(activeStockProvider, activeStockSymbol)
    if (!MarketData.isAllowedRequestUrl(activeStockUrl, activeStockProvider, activeStockSymbol)) {
      stockError = strings.t("errors.blockedUrl")
      stockIndex++
      stockProviderIndex = 0
      fetchNextStock()
      return
    }
    stockProcess.command = MarketData.curlCommand(activeStockUrl)
    stockProcess.running = true
  }

  function finishStockRequest(raw) {
    if (activeStockUrl !== MarketData.requestUrl(activeStockProvider, activeStockSymbol) ||
        !MarketData.isAllowedRequestUrl(activeStockUrl, activeStockProvider, activeStockSymbol)) {
      stockError = strings.t("errors.blockedUrl")
      stockProviderIndex = MarketData.stockProviders(activeStockSymbol).length
      fetchNextStock()
      return
    }
    var quote = activeStockProvider === "nasdaq"
      ? MarketData.parseNasdaqResponse(raw, activeStockSymbol)
      : activeStockProvider === "stooq"
        ? MarketData.parseStooqResponse(raw, activeStockSymbol)
        : MarketData.parseYahooResponse(raw, activeStockSymbol)
    if (quote) {
      pendingStockQuotes = pendingStockQuotes.concat([quote])
      stockIndex++
      stockProviderIndex = 0
    } else {
      if (failedStockProviders.indexOf(activeStockProvider) === -1)
        failedStockProviders = failedStockProviders.concat([activeStockProvider])
      stockProviderIndex++
    }
    fetchNextStock()
  }

  function mergeStockQuotes(updated, previous) {
    var result = []
    for (var i = 0; i < fetchSymbols.length; i++) {
      var symbol = fetchSymbols[i]
      var quote = null
      for (var j = 0; j < updated.length; j++)
        if (updated[j].symbol === symbol && !updated[j].error) quote = updated[j]
      if (!quote) {
        for (var k = 0; k < previous.length; k++) {
          if (previous[k].symbol === symbol && !previous[k].error)
            quote = Object.assign({}, previous[k], { lastKnown: true })
        }
      }
      result.push(quote || { symbol: symbol, error: true })
    }
    return result
  }

  function formatted(value, decimals) {
    return Commons.I18n.formatNumber(value, decimals)
  }

  function ageLabel(date) {
    var age = MarketData.ageInCalendarDays(date, new Date())
    if (age < 0) return strings.t("data.dateUnavailable")
    return strings.t("data.asOf").arg(date).arg(age === 0
      ? strings.t("data.today")
      : age === 1 ? strings.t("data.oneDayAgo") : strings.t("data.daysAgo").arg(age))
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰄪"
    tooltipText: strings.t("panel.title")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) {
        if (root.popupOpen) root.close()
        else root.openPanel()
      }
    }
  }

  Process {
    id: currencyProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.finishCurrencyRequest(String(text || ""))
    }
  }

  Process {
    id: stockProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.finishStockRequest(String(text || ""))
    }
  }

  SeriesFetcher {
    id: fetcher
    onReceived: function (key, raw) { root.finishGraphRequest(key, raw) }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(content.implicitHeight)

    MarketPanel {
      id: content
      width: parent.width
      maxHeight: popup.availableCardHeight - popup.verticalContentInset
      market: root
      strings: root.translations
    }
  }
}
