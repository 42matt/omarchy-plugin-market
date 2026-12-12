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
  // 0 Market, 1 Currencies, 2 Commodities, 3 Clocks.
  property int selectedTab: 0
  property var currencyQuotes: []
  property var stockQuotes: []
  // Graph data: currency history by code, and the latest day's series by symbol or currency code.
  property var currencyHistory: ({})
  property var intradaySeries: ({})
  // A year of prices for the large graph, by symbol or pair ("PLN/EUR"); fetched when opened.
  property var yearSeries: ({})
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
  // When each piece of data arrived, and which hosts are paused until when.
  property var fetchedAt: ({})
  property var blockedUntil: ({})
  // The current time, kept up to date while the popup is open.
  property double now: Date.now()
  property double lastForcedRefresh: 0
  readonly property bool canRefresh: !loading && now - lastForcedRefresh >= MarketData.REFRESH_COOLDOWN_MS
  // Minutes until the last paused source may be asked again; 0 if none is paused.
  readonly property int blockedMinutes: Object.keys(blockedUntil).reduce(function (most, host) {
    return Math.max(most, Math.ceil((blockedUntil[host] - now) / 60000))
  }, 0)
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

  onSelectedTabChanged: if (popupOpen && selectedTab === 3) fetchClocks()

  onWatchlistKeyChanged: {
    if (!popupOpen) return
    startStockRefresh()
    fetchGraphs()
  }

  Timer {
    // Every second on the Clocks tab, so its clock and now line stay live.
    interval: root.selectedTab === 3 ? 1000 : 5000
    running: root.popupOpen
    repeat: true
    onTriggered: root.now = Date.now()
  }

  function close() { popupOpen = false }

  function openPanel() {
    popupOpen = true
    now = Date.now()
    refresh()
  }

  // Downloads only what is out of date, or everything when `force` is true.
  function refresh(force) {
    fetchCurrencies(force)
    startStockRefresh(force)
    fetchGraphs(force)
    if (selectedTab === 3) fetchClocks(force)
  }

  // Each exchange's session comes with its index's latest day.
  function fetchClocks(force) {
    MarketData.EXCHANGES.forEach(function (exchange) {
      if (force || !isFresh("day:" + exchange.symbol, MarketData.PRICE_TTL_MS)) requestDay(exchange.symbol, 0)
    })
  }

  function exchangeStatus(exchange) {
    var day = intradaySeries[exchange.symbol]
    return MarketData.exchangeStatus(day ? day.session : null, now, fetchedAt["day:" + exchange.symbol])
  }

  // The Refresh button.
  function forceRefresh() {
    now = Date.now()
    if (!canRefresh) return
    lastForcedRefresh = now
    refresh(true)
  }

  function isFresh(key, ttl) {
    return MarketData.isFresh(fetchedAt[key], ttl, Date.now())
  }

  function markFetched(key) {
    var next = Object.assign({}, fetchedAt)
    next[key] = Date.now()
    fetchedAt = next
    now = Date.now()
  }

  function isBlocked(url) {
    return (blockedUntil[MarketData.urlHost(url)] || 0) > Date.now()
  }

  function noteRateLimit(url, errorText) {
    if (!MarketData.isRateLimited(errorText)) return
    var next = Object.assign({}, blockedUntil)
    next[MarketData.urlHost(url)] = Date.now() + MarketData.BLOCK_MS
    now = Date.now()
    blockedUntil = next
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
  function fetchGraphs(force) {
    if (!intraday) {
      var url = MarketData.currencyHistoryUrl()
      if ((force || !isFresh("history", MarketData.RATE_TTL_MS)) && !isBlocked(url))
        fetcher.request("history", url)
      return
    }
    var ids = allSymbols.concat(MarketData.CURRENCIES.map(function (currency) { return currency.code }))
    for (var i = 0; i < ids.length; i++) {
      var key = "day:" + ids[i]
      if (force || !isFresh(key, MarketData.PRICE_TTL_MS)) requestDay(ids[i], 0)
    }
  }

  // What the large graph of `id` (a symbol, or a pair like "PLN/EUR") needs for `range`
  // ("1D", "1M" or "1Y"), downloaded unless it is fresh.
  function fetchDetail(id, range) {
    var pair = id.split("/")
    if (range === "1Y") {
      if (!isFresh("year:" + id, MarketData.RATE_TTL_MS)) requestYear(id, 0)
    } else if (range === "1D") {
      var ids = pair.length === 2 ? pair.filter(function (code) { return code !== "PLN" }) : [id]
      ids.forEach(function (one) {
        if (!isFresh("day:" + one, MarketData.PRICE_TTL_MS)) requestDay(one, 0)
      })
    } else if (pair.length === 2) {
      var url = MarketData.currencyHistoryUrl()
      if (!isFresh("history", MarketData.RATE_TTL_MS) && !isBlocked(url)) fetcher.request("history", url)
    }
  }

  function requestYear(id, index) {
    var urls = MarketData.yearUrls(id)
    for (var i = index; i < urls.length; i++) {
      if (isBlocked(urls[i])) continue
      fetcher.request("year:" + id, urls[i])
      return
    }
  }

  // Asks the first source from `index` on that is not paused.
  function requestDay(id, index) {
    var urls = MarketData.intradayUrls(id)
    for (var i = index; i < urls.length; i++) {
      if (isBlocked(urls[i])) continue
      fetcher.request("day:" + id, urls[i])
      return
    }
  }

  // A failed download tries the next source, and otherwise keeps the graph already shown.
  function finishGraphRequest(key, raw, errorText, url) {
    noteRateLimit(url, errorText)
    if (key === "history") {
      var history = MarketData.parseCurrencyHistory(raw)
      if (!history) return
      currencyHistory = history
      markFetched(key)
      return
    }
    if (key.indexOf("year:") === 0) {
      var yearId = key.slice("year:".length)
      var yearUrls = MarketData.yearUrls(yearId)
      var year = MarketData.parseYearResponse(raw, yearId, url)
      if (!year) {
        if (yearUrls.indexOf(url) !== -1) requestYear(yearId, yearUrls.indexOf(url) + 1)
        return
      }
      var years = Object.assign({}, yearSeries)
      years[yearId] = year
      yearSeries = years
      markFetched(key)
      return
    }
    var id = key.slice("day:".length)
    var urls = MarketData.intradayUrls(id)
    var series = urls.indexOf(url) !== -1 ? MarketData.parseDayResponse(raw, id, url) : null
    if (!series) {
      if (urls.indexOf(url) !== -1) requestDay(id, urls.indexOf(url) + 1)
      return
    }
    var next = Object.assign({}, intradaySeries)
    next[id] = series
    intradaySeries = next
    markFetched(key)
  }

  function stockQuote(symbol) {
    for (var i = 0; i < stockQuotes.length; i++)
      if (stockQuotes[i].symbol === symbol) return stockQuotes[i]
    return null
  }

  function fetchCurrencies(force) {
    if (currencyLoading) return
    if (!force && isFresh("rates", MarketData.RATE_TTL_MS)) return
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
    if (!MarketData.isAllowedCurrencyUrl(url, provider) || isBlocked(url)) {
      currencyProviderIndex++
      launchCurrencyProvider()
      return
    }
    currencyProcess.command = MarketData.curlCommand(url)
    currencyProcess.running = true
  }

  function finishCurrencyRequest(raw, errorText) {
    var provider = MarketData.CURRENCY_PROVIDERS[currencyProviderIndex]
    var url = MarketData.currencyUrl(provider)
    if (!MarketData.isAllowedCurrencyUrl(url, provider)) {
      currencyProviderIndex++
      launchCurrencyProvider()
      return
    }
    noteRateLimit(url, errorText)
    var parsed = MarketData.parseCurrencyResponse(raw, provider)
    if (parsed) {
      currencyQuotes = parsed
      markFetched("rates")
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

  function startStockRefresh(force) {
    // Restarting mid-request would mix up the answers, so run again afterwards.
    if (stockLoading) {
      stockRefreshPending = true
      return
    }
    var wanted = allSymbols.filter(function (symbol) {
      return force || !isFresh("quote:" + symbol, MarketData.PRICE_TTL_MS)
    })
    if (wanted.length === 0) return
    fetchSymbols = wanted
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
    if (isBlocked(activeStockUrl)) {
      stockProviderIndex++
      fetchNextStock()
      return
    }
    stockProcess.command = MarketData.curlCommand(activeStockUrl)
    stockProcess.running = true
  }

  function finishStockRequest(raw, errorText) {
    if (activeStockUrl !== MarketData.requestUrl(activeStockProvider, activeStockSymbol) ||
        !MarketData.isAllowedRequestUrl(activeStockUrl, activeStockProvider, activeStockSymbol)) {
      stockError = strings.t("errors.blockedUrl")
      stockProviderIndex = MarketData.stockProviders(activeStockSymbol).length
      fetchNextStock()
      return
    }
    noteRateLimit(activeStockUrl, errorText)
    var quote = MarketData.parseStockResponse(activeStockProvider, raw, activeStockSymbol)
    if (quote) {
      markFetched("quote:" + activeStockSymbol)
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

  // Replaces the quotes just fetched and keeps all the others. A failed fetch keeps
  // the old quote, marked as the last one known.
  function mergeStockQuotes(updated, previous) {
    var bySymbol = {}
    previous.forEach(function (quote) { bySymbol[quote.symbol] = quote })
    updated.forEach(function (quote) {
      var old = bySymbol[quote.symbol]
      bySymbol[quote.symbol] = quote.error && old && !old.error
        ? Object.assign({}, old, { lastKnown: true }) : quote
    })
    return Object.keys(bySymbol).map(function (symbol) { return bySymbol[symbol] })
  }

  function formatted(value, decimals) {
    return Commons.I18n.formatNumber(value, decimals)
  }

  function ageLabel(date) {
    var age = MarketData.ageInCalendarDays(date, new Date())
    if (age < 0) return strings.t("data.dateUnavailable")
    return strings.t("data.asOf").arg(MarketData.displayDate(date)).arg(age === 0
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

  // Results are handled once curl has exited, when both its output and errors are in.
  Process {
    id: currencyProcess
    stdout: StdioCollector { id: currencyOutput; waitForEnd: true }
    stderr: StdioCollector { id: currencyErrors; waitForEnd: true }
    onExited: Qt.callLater(function () {
      root.finishCurrencyRequest(String(currencyOutput.text || ""), String(currencyErrors.text || ""))
    })
  }

  Process {
    id: stockProcess
    stdout: StdioCollector { id: stockOutput; waitForEnd: true }
    stderr: StdioCollector { id: stockErrors; waitForEnd: true }
    onExited: Qt.callLater(function () {
      root.finishStockRequest(String(stockOutput.text || ""), String(stockErrors.text || ""))
    })
  }

  SeriesFetcher {
    id: fetcher
    isBlocked: root.isBlocked
    onReceived: function (key, raw, errorText, url) { root.finishGraphRequest(key, raw, errorText, url) }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(content.detailId !== "" ? 600 : 380))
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
