// Provider details and response parsing stay independent from the QML layout.
// Only these fixed HTTPS endpoints and the symbols below can be requested.
var CURRENCIES = [
  { code: "EUR", name: "Euro" },
  { code: "USD", name: "US dollar" },
  { code: "GBP", name: "British pound" },
  { code: "CHF", name: "Swiss franc" },
  { code: "JPY", name: "Japanese yen" },
  { code: "CNY", name: "Chinese yuan" }
]

// The ETFs the user can choose from. Names are fund names, so they are not translated.
// The instruments the user can choose from. `label` is shown instead of the symbol.
// ETF prices are in US dollars unless `currency` says otherwise; indexes are in points.
// Names are proper names, so they are not translated.
var STOCK_CATALOG = [
  // Only Yahoo carries these indexes.
  { type: "index", symbol: "^GSPC", label: "S&P 500", name: "United States", providers: ["yahoo"] },
  { type: "index", symbol: "^FTSE", label: "FTSE 100", name: "United Kingdom", providers: ["yahoo"] },
  { type: "index", symbol: "^GDAXI", label: "DAX", name: "Germany", providers: ["yahoo"] },
  // Yahoo has no daily history for WIG20, so it is built from 90-minute bars.
  { type: "index", symbol: "WIG20.WA", label: "WIG20", name: "Warsaw", providers: ["yahoo"], interval: "90m" },
  { type: "index", symbol: "^DJI", label: "Dow Jones", name: "United States", providers: ["yahoo"] },
  { type: "index", symbol: "^IXIC", label: "Nasdaq Comp.", name: "United States", providers: ["yahoo"] },
  { type: "index", symbol: "^STOXX50E", label: "Stoxx 50", name: "Eurozone", providers: ["yahoo"] },
  { type: "index", symbol: "^FCHI", label: "CAC 40", name: "France", providers: ["yahoo"] },
  { type: "index", symbol: "^N225", label: "Nikkei 225", name: "Japan", providers: ["yahoo"] },
  { type: "index", symbol: "^990100-USD-STRD", label: "MSCI World", name: "Global", providers: ["yahoo"] },

  // European (UCITS) ETFs, looked up on justETF by ISIN. justETF merges every venue the
  // fund trades on, so its day runs about 07:30-23:00 instead of one exchange's hours.
  // Yahoo, under the symbol, is the fallback.
  { type: "etf", symbol: "SWRD.AS", label: "SWRD", name: "SPDR MSCI World", currency: "EUR", isin: "IE00BFY0GT14", providers: ["justetf", "yahoo"] },
  { type: "etf", symbol: "VWCE.DE", label: "VWCE", name: "Vanguard FTSE All-World", currency: "EUR", isin: "IE00BK5BQT80", providers: ["justetf", "yahoo"] },
  { type: "etf", symbol: "EUNL.DE", label: "EUNL", name: "iShares Core MSCI World", currency: "EUR", isin: "IE00B4L5Y983", providers: ["justetf", "yahoo"] },
  { type: "etf", symbol: "SPYI.DE", label: "SPYI", name: "SPDR MSCI ACWI IMI", currency: "EUR", isin: "IE00B3YLTY66", providers: ["justetf", "yahoo"] },
  { type: "etf", symbol: "SXR8.DE", label: "SXR8", name: "iShares Core S&P 500", currency: "EUR", isin: "IE00B5BMR087", providers: ["justetf", "yahoo"] },
  { type: "etf", symbol: "IS3N.DE", label: "IS3N", name: "iShares Core MSCI EM IMI", currency: "EUR", isin: "IE00BKM4GZ66", providers: ["justetf", "yahoo"] },
  { type: "etf", symbol: "SPY", name: "SPDR S&P 500" },
  { type: "etf", symbol: "VOO", name: "Vanguard S&P 500" },
  { type: "etf", symbol: "VTI", name: "Vanguard Total US Market" },
  { type: "etf", symbol: "VT", name: "Vanguard Total World" },
  { type: "etf", symbol: "QQQ", name: "Invesco Nasdaq-100" },
  { type: "etf", symbol: "DIA", name: "SPDR Dow Jones" },
  { type: "etf", symbol: "IWM", name: "iShares Russell 2000" },
  { type: "etf", symbol: "VEA", name: "Vanguard Developed Markets" },
  { type: "etf", symbol: "VWO", name: "Vanguard Emerging Markets" },
  { type: "etf", symbol: "VGK", name: "Vanguard Europe" },
  { type: "etf", symbol: "SCHD", name: "Schwab US Dividend" },
  { type: "etf", symbol: "BND", name: "Vanguard Total Bond" },
  { type: "etf", symbol: "GLD", name: "SPDR Gold" },

  // Commodity futures (the nearest contract), also only from Yahoo.
  { type: "commodity", symbol: "GC=F", label: "Gold", name: "per troy ounce", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "SI=F", label: "Silver", name: "per troy ounce", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "BZ=F", label: "Brent oil", name: "per barrel", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "NG=F", label: "Natural gas", name: "per MMBtu", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "CL=F", label: "WTI oil", name: "per barrel", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "PL=F", label: "Platinum", name: "per troy ounce", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "HG=F", label: "Copper", name: "per pound", currency: "USD", providers: ["yahoo"] },
  { type: "commodity", symbol: "ZW=F", label: "Wheat", name: "per bushel", currency: "US¢", providers: ["yahoo"] },
  { type: "commodity", symbol: "ZC=F", label: "Corn", name: "per bushel", currency: "US¢", providers: ["yahoo"] },
  { type: "commodity", symbol: "KC=F", label: "Coffee", name: "per pound", currency: "US¢", providers: ["yahoo"] },
  { type: "commodity", symbol: "SB=F", label: "Sugar", name: "per pound", currency: "US¢", providers: ["yahoo"] },
  { type: "commodity", symbol: "CC=F", label: "Cocoa", name: "per tonne", currency: "USD", providers: ["yahoo"] }
]
var STOCK_SYMBOLS = STOCK_CATALOG.map(function (stock) { return stock.symbol })
var DEFAULT_WATCHLIST = ["^GSPC", "^FTSE", "^GDAXI", "WIG20.WA", "SWRD.AS"]
var DEFAULT_COMMODITIES = ["GC=F", "SI=F", "BZ=F", "NG=F"]
// Gains and losses always use these, never the theme: some themes make accent and
// urgent the same hue, which would turn a falling graph green.
var UP_COLOR = "#3fb950"
var DOWN_COLOR = "#f85149"
var MAX_WATCHED = 10 // per list
var HISTORY_DAYS = 31
var MAX_HISTORY_ROWS = 40
var MAX_INTRADAY_POINTS = 200 // also the limit for history built from shorter bars
var STOCK_PROVIDERS = ["nasdaq", "stooq", "yahoo"]
var CURRENCY_PROVIDERS = ["frankfurter", "exchange-rate-api"]
var MAX_RESPONSE_CHARS = 32768
// justETF's day graph has a point per minute: about 130 KB, 9 KB compressed.
var MAX_LARGE_RESPONSE_CHARS = 262144

function isDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false
  var date = new Date(value + "T00:00:00Z")
  return isFinite(date.getTime()) && date.toISOString().slice(0, 10) === value
}

function isNotFutureDate(value) {
  return isDate(value) && value <= new Date().toISOString().slice(0, 10)
}

// Numbers only: no coercion of strings, booleans or arrays.
function isFinitePositive(value) {
  return typeof value === "number" && isFinite(value) && value > 0
}

// For providers that send prices as text. Returns NaN unless it is a plain decimal.
function parseDecimal(value) {
  return typeof value === "string" && /^\d+(\.\d+)?$/.test(value) ? Number(value) : NaN
}

// Nasdaq formats prices like "$1,234.56".
function parseNasdaqPrice(value) {
  return typeof value === "string" ? parseDecimal(value.replace(/[$,]/g, "")) : NaN
}

// Each symbol belongs to one tab's list: "commodity" or "market".
function symbolGroup(symbol) {
  var stock = findStock(symbol)
  if (!stock) return ""
  return stock.type === "commodity" ? "commodity" : "market"
}

// Keeps only the group's symbols, without duplicates, up to the limit. The group is "market" unless given.
// A missing list means the user has not chosen yet; an empty one is a choice.
function sanitizeWatchlist(list, group) {
  group = group || "market"
  if (!list || typeof list.length !== "number" || typeof list === "string")
    return (group === "commodity" ? DEFAULT_COMMODITIES : DEFAULT_WATCHLIST).slice()
  var result = []
  for (var i = 0; i < list.length && result.length < MAX_WATCHED; i++) {
    if (symbolGroup(list[i]) === group && result.indexOf(list[i]) === -1) result.push(list[i])
  }
  return result
}

// Stars or unstars a symbol. Returns a new list; adding past the limit changes nothing.
function toggleWatched(list, symbol, group) {
  group = group || "market"
  var result = sanitizeWatchlist(list, group)
  var index = result.indexOf(symbol)
  if (index !== -1) result.splice(index, 1)
  else if (symbolGroup(symbol) === group && result.length < MAX_WATCHED) result.push(symbol)
  return result
}

// Every currency that can be compared. Downloaded rates are per 1 PLN.
var CURRENCY_CODES = ["PLN"].concat(CURRENCIES.map(function (currency) { return currency.code }))

function sanitizeBaseCurrency(code) {
  return CURRENCY_CODES.indexOf(code) !== -1 ? code : "PLN"
}

// The saved order, followed by any currency it does not mention.
function sanitizeCurrencyOrder(list) {
  var codes = CURRENCY_CODES
  var result = []
  if (list && typeof list.length === "number" && typeof list !== "string") {
    for (var i = 0; i < list.length; i++)
      if (codes.indexOf(list[i]) !== -1 && result.indexOf(list[i]) === -1) result.push(list[i])
  }
  return result.concat(codes.filter(function (code) { return result.indexOf(code) === -1 }))
}

// Returns a copy of the list with one item moved to another position.
function moveItem(list, from, to) {
  var result = list.slice()
  if (from >= 0 && from < result.length && to >= 0 && to < result.length)
    result.splice(to, 0, result.splice(from, 1)[0])
  return result
}

// Reorders the pairs on screen, which are the full order without the main currency.
function moveCurrency(order, base, from, to) {
  var shown = order.filter(function (code) { return code !== base })
  return moveItem(order, order.indexOf(shown[from]), order.indexOf(shown[to]))
}

// How much of `quote` one `base` buys over the month, from per-PLN history.
function crossHistory(history, base, quote) {
  var dates = history && history.dates
  if (!dates) return { points: [], dates: [] }
  var points = dates.map(function (date, i) {
    return (quote === "PLN" ? 1 : history[quote][i]) / (base === "PLN" ? 1 : history[base][i])
  })
  return { points: points, dates: dates }
}

// The same for the latest day. `series` holds each currency's { points, times } per PLN.
// The two sides may have different times, so each keeps its last price until its next one.
function crossIntraday(series, base, quote) {
  var from = base === "PLN" ? null : series[base]
  var to = quote === "PLN" ? null : series[quote]
  if ((base !== "PLN" && !from) || (quote !== "PLN" && !to)) return null
  if (!from) return to
  if (!to) return { points: from.points.map(function (price) { return 1 / price }), times: from.times }
  var fromAt = {}
  var toAt = {}
  from.times.forEach(function (time, i) { if (time !== null) fromAt[time] = from.points[i] })
  to.times.forEach(function (time, i) { if (time !== null) toAt[time] = to.points[i] })
  var all = Object.keys(Object.assign({}, fromAt, toAt)).map(Number).sort(function (a, b) { return a - b })
  var fromPrice = from.points[0]
  var toPrice = to.points[0]
  var points = []
  var times = []
  // The previous close, which has no time.
  if (from.times[0] === null && to.times[0] === null) {
    points.push(toPrice / fromPrice)
    times.push(null)
  }
  all.forEach(function (time) {
    if (fromAt[time] !== undefined) fromPrice = fromAt[time]
    if (toAt[time] !== undefined) toPrice = toAt[time]
    points.push(toPrice / fromPrice)
    times.push(time)
  })
  return { points: points, times: times }
}

// How the main currency changed against each of the others, in percent, best first.
// `perPln` holds each currency's graph points per 1 PLN. Empty until all are there.
function compareCurrencies(perPln, base) {
  var growth = {}
  for (var i = 0; i < CURRENCY_CODES.length; i++) {
    var code = CURRENCY_CODES[i]
    var points = code === "PLN" ? [1, 1] : perPln[code]
    if (!points || points.length < 2) return []
    growth[code] = points[points.length - 1] / points[0]
  }
  return CURRENCY_CODES.filter(function (code) { return code !== base }).map(function (code) {
    // The main currency gained if it now buys more of the other one.
    return { code: code, change: (growth[code] / growth[base] - 1) * 100 }
  }).sort(function (a, b) { return b.change - a.change })
}

// Enough decimals to show movement in both large and tiny exchange rates.
function rateDecimals(value) {
  if (value >= 100) return 2
  return value >= 0.1 ? 4 : 6
}

// "2026-12-11" as shown to the user: "11-12-2026". Anything else is returned unchanged.
function displayDate(value) {
  return isDate(value) ? value.split("-").reverse().join("-") : value
}

function displayDates(list) {
  return (list || []).map(displayDate)
}

// How much a graph rose or fell from its first point to its last, in percent.
function percentChange(points) {
  if (!points || points.length < 2) return null
  return (points[points.length - 1] / points[0] - 1) * 100
}

function findStock(symbol) {
  for (var i = 0; i < STOCK_CATALOG.length; i++)
    if (STOCK_CATALOG[i].symbol === symbol) return STOCK_CATALOG[i]
  return null
}

// The providers that carry this symbol, in the order to try them.
function stockProviders(symbol) {
  var stock = findStock(symbol)
  return stock ? stock.providers || STOCK_PROVIDERS : []
}

// Empty for indexes, which have no currency.
function stockCurrency(symbol) {
  var stock = findStock(symbol)
  return stock && stock.type !== "index" ? stock.currency || "USD" : ""
}

function stockLabel(symbol) {
  var stock = findStock(symbol)
  return stock ? stock.label || stock.symbol : ""
}

function justEtfChartUrl(isin, query) {
  return "https://www.justetf.com/api/etfs/" + isin +
    "/performance-chart?locale=en&currency=EUR&valuesType=MARKET_VALUE&reduceData=false&includeDividends=false&" + query
}

function yahooChartUrl(symbol, query) {
  return "https://query1.finance.yahoo.com/v8/finance/chart/" + symbol.replace("^", "%5E") + "?" + query
}

function historyStartDate(endDate) {
  var start = new Date(endDate + "T00:00:00Z")
  start.setUTCDate(start.getUTCDate() - HISTORY_DAYS)
  return start.toISOString().slice(0, 10)
}

function requestUrl(provider, symbol, today) {
  if (stockProviders(symbol).indexOf(provider) === -1) return ""
  var endDate = isDate(today) ? today : new Date().toISOString().slice(0, 10)
  var startDate = historyStartDate(endDate)
  if (provider === "nasdaq")
    return "https://api.nasdaq.com/api/quote/" + symbol + "/historical?assetclass=etf&fromdate=" +
      startDate + "&todate=" + endDate + "&limit=" + MAX_HISTORY_ROWS
  if (provider === "stooq") {
    return "https://stooq.com/q/d/l/?s=" + symbol.toLowerCase() + ".us&i=d&d1=" +
      startDate.replace(/-/g, "") + "&d2=" + endDate.replace(/-/g, "")
  }
  if (provider === "justetf")
    return justEtfChartUrl(findStock(symbol).isin, "dateFrom=" + startDate + "&dateTo=" + endDate)
  if (provider === "yahoo")
    return yahooChartUrl(symbol, "range=1mo&interval=" + (findStock(symbol).interval || "1d"))
  return ""
}

function isAllowedRequestUrl(url, provider, symbol) {
  return typeof url === "string" && url !== "" && url === requestUrl(provider, symbol)
}

function currencyUrl(provider) {
  if (provider === undefined || provider === "frankfurter")
    return "https://api.frankfurter.dev/v1/latest?base=PLN&symbols=EUR,USD,GBP,CHF,JPY,CNY"
  if (provider === "exchange-rate-api")
    return "https://open.er-api.com/v6/latest/PLN"
  return ""
}

function isAllowedCurrencyUrl(url, provider) {
  return typeof url === "string" && url !== "" && url === currencyUrl(provider)
}

// How long downloaded data is reused before asking again.
var PRICE_TTL_MS = 5 * 60 * 1000 // prices and latest-day graphs
var RATE_TTL_MS = 60 * 60 * 1000 // exchange rates and their history, which change about daily
var REFRESH_COOLDOWN_MS = 30 * 1000 // shortest gap between presses of Refresh
var BLOCK_MS = 15 * 60 * 1000 // pause after a source says we ask too often

// When the weekend closure that `now` falls in began, or -1 on a trading day. Stock
// exchanges, the futures behind commodity prices and currency trading are all shut
// from Saturday 00:00 UTC (after Friday's late sessions) until Sunday 22:00 UTC,
// shortly before futures and currencies reopen.
function weekendStart(now) {
  var date = new Date(now)
  var day = date.getUTCDay()
  var midnight = Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
  if (day === 6) return midnight
  if (day === 0 && date.getUTCHours() < 22) return midnight - 86400000
  return -1
}

// `time` is when the data arrived, or undefined if it never did. Over the weekend,
// anything downloaded since the markets closed stays fresh until they reopen.
function isFresh(time, ttl, now) {
  if (time === undefined) return false
  if (now - time < ttl) return true
  var closed = weekendStart(now)
  return closed !== -1 && time >= closed
}

// curl -f reports an HTTP error on stderr; 429 means "Too Many Requests".
function isRateLimited(errorText) {
  return /returned error: 429\b/.test(String(errorText))
}

function urlHost(url) {
  return String(url).split("/")[2] || ""
}

function isJustEtfUrl(url) {
  return urlHost(url) === "www.justetf.com"
}

// Every request goes through curl with the same limits. justETF's day graph is larger,
// so it is downloaded compressed with a higher cap (curl counts the unpacked bytes).
function curlCommand(url) {
  var large = isJustEtfUrl(url)
  return [
    "curl", "-fsS", "--max-time", "5",
    "--max-filesize", String(large ? MAX_LARGE_RESPONSE_CHARS : MAX_RESPONSE_CHARS),
    "--proto", "=https", "--max-redirs", "0",
    "-H", "User-Agent: 42matt.market/0.1.0 (Omarchy shell plugin)",
    "-H", "Accept: application/json, text/plain, */*"
  ].concat(large ? ["--compressed", url] : [url])
}

function currencyHistoryUrl(today) {
  var endDate = isDate(today) ? today : new Date().toISOString().slice(0, 10)
  return "https://api.frankfurter.dev/v1/" + historyStartDate(endDate) +
    "..?base=PLN&symbols=EUR,USD,GBP,CHF,JPY,CNY"
}

// id is an ETF symbol or a currency code. Only Yahoo offers intraday data.
function intradaySymbol(id) {
  if (STOCK_SYMBOLS.indexOf(id) !== -1) return id
  for (var i = 0; i < CURRENCIES.length; i++)
    if (CURRENCIES[i].code === id) return "PLN" + id + "=X"
  return ""
}

// Where to get the latest day, best first: justETF for funds that have an ISIN, then Yahoo.
function intradayUrls(id) {
  var symbol = intradaySymbol(id)
  if (!symbol) return []
  var stock = findStock(symbol)
  var urls = stock && stock.isin ? [justEtfChartUrl(stock.isin, "period=D1")] : []
  return urls.concat([yahooChartUrl(symbol, "range=1d&interval=15m")])
}

function intradayUrl(id) {
  return intradayUrls(id)[0] || ""
}

var MAX_DAY_POINTS = 120 // justETF's minute points are thinned to about this many

// justETF's series: [{ date: ISO time or day, value: { raw } }], oldest first.
function justEtfRows(series, limit) {
  if (!series || typeof series.length !== "number" || series.length > limit) return null
  var rows = []
  for (var i = 0; i < series.length; i++) {
    var item = series[i]
    var price = item && item.value && item.value.raw
    var time = item && typeof item.date === "string" ? Date.parse(item.date) : NaN
    if (isFinitePositive(price) && isFinite(time) && (rows.length === 0 || time > rows[rows.length - 1].time))
      rows.push({ time: time, date: item.date, price: price })
  }
  return rows
}

function parseJustEtfIntraday(raw, id) {
  var stock = findStock(intradaySymbol(id))
  if (!stock || !stock.isin || typeof raw !== "string" || raw.length === 0 ||
      raw.length > MAX_LARGE_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var rows = justEtfRows(data && data.series, 2000)
  if (!rows || rows.length < 2) return null
  var step = Math.ceil(rows.length / MAX_DAY_POINTS)
  var points = []
  var times = []
  for (var i = 0; i < rows.length; i++) {
    if (i % step !== 0 && i !== rows.length - 1) continue
    points.push(rows[i].price)
    times.push(Math.round(rows[i].time / 1000))
  }
  // Starts at the previous day's last price, like Yahoo's previous close.
  var previous = justEtfRows(data.prevDaySeries, 2000)
  if (previous && previous.length > 0) {
    points.unshift(previous[previous.length - 1].price)
    times.unshift(null)
  }
  return { points: points, times: times }
}

// A year of prices for the large graph. `id` is a symbol or a pair like "PLN/EUR".
// Yahoo's daily year is too close to the size limit, so it gives weekly points.
function yearUrls(id, today) {
  var endDate = isDate(today) ? today : new Date().toISOString().slice(0, 10)
  var start = new Date(endDate + "T00:00:00Z")
  start.setUTCFullYear(start.getUTCFullYear() - 1)
  var weekly = "range=1y&interval=1wk"
  var pair = String(id).split("/")
  if (pair.length === 2) {
    if (CURRENCY_CODES.indexOf(pair[0]) === -1 || CURRENCY_CODES.indexOf(pair[1]) === -1 || pair[0] === pair[1])
      return []
    return [yahooChartUrl(pair[0] + pair[1] + "=X", weekly)]
  }
  var stock = findStock(id)
  if (!stock) return []
  var urls = stock.isin
    ? [justEtfChartUrl(stock.isin, "dateFrom=" + start.toISOString().slice(0, 10) + "&dateTo=" + endDate)] : []
  return urls.concat([yahooChartUrl(id, weekly)])
}

// Returns { points, dates }, oldest first, or null.
function parseYearResponse(raw, id, url) {
  if (yearUrls(id).indexOf(url) === -1 || typeof raw !== "string" || raw.length === 0 ||
      raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var rows = []
  if (isJustEtfUrl(url)) {
    rows = (justEtfRows(data && data.series, 400) || []).filter(function (row) {
      var day = new Date(row.time).getUTCDay()
      return isDate(row.date) && day !== 0 && day !== 6
    })
  } else {
    var result = data && data.chart && data.chart.result && data.chart.result[0]
    var symbol = String(id).indexOf("/") !== -1 ? id.replace("/", "") + "=X" : id
    if (!result || !result.meta || result.meta.symbol !== symbol) return null
    var timestamps = result.timestamp
    var quotes = result.indicators && result.indicators.quote && result.indicators.quote[0]
    var closes = quotes && quotes.close
    if (!timestamps || !closes || timestamps.length > MAX_INTRADAY_POINTS) return null
    for (var i = 0; i < timestamps.length; i++) {
      if (!isFinitePositive(timestamps[i]) || !isFinitePositive(closes[i])) continue
      var date = new Date(timestamps[i] * 1000).toISOString().slice(0, 10)
      if (rows.length === 0 || date > rows[rows.length - 1].date) rows.push({ date: date, price: closes[i] })
    }
  }
  if (rows.length < 2) return null
  return {
    points: rows.map(function (row) { return row.price }),
    dates: rows.map(function (row) { return row.date.slice(0, 10) })
  }
}

function parseDayResponse(raw, id, url) {
  return isJustEtfUrl(url) ? parseJustEtfIntraday(raw, id) : parseIntradayResponse(raw, id)
}

// Returns { CODE: [oldest, ..., newest] } for every currency, plus the matching `dates`, or null.
function parseCurrencyHistory(raw) {
  if (typeof raw !== "string" || raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  if (!data || data.base !== "PLN" || !data.rates) return null
  var dates = Object.keys(data.rates).filter(isNotFutureDate).sort()
  if (dates.length < 2 || dates.length > MAX_HISTORY_ROWS) return null
  var history = { dates: dates }
  for (var i = 0; i < CURRENCIES.length; i++) {
    var code = CURRENCIES[i].code
    var points = []
    for (var j = 0; j < dates.length; j++) {
      var value = data.rates[dates[j]] && data.rates[dates[j]][code]
      if (!isFinitePositive(value)) return null
      points.push(value)
    }
    history[code] = points
  }
  return history
}

// Returns the latest day as { points, times }, oldest first, or null. `times` are
// Unix seconds. The line starts at the previous close, so it rises or falls in step
// with the day's change; that first point has no time (null).
function parseIntradayResponse(raw, id) {
  var symbol = intradaySymbol(id)
  if (!symbol || typeof raw !== "string" || raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var result = data && data.chart && data.chart.result && data.chart.result[0]
  if (!result || !result.meta || result.meta.symbol !== symbol) return null
  var quotes = result.indicators && result.indicators.quote && result.indicators.quote[0]
  var closes = quotes && quotes.close
  if (!closes || !(closes.length <= MAX_INTRADAY_POINTS)) return null
  var points = []
  var times = []
  for (var i = 0; i < closes.length; i++) {
    if (!isFinitePositive(closes[i])) continue
    var time = result.timestamp && result.timestamp[i]
    points.push(closes[i])
    times.push(isFinitePositive(time) ? time : null)
  }
  if (points.length < 2) return null
  var previousClose = result.meta.chartPreviousClose
  if (isFinitePositive(previousClose)) {
    points.unshift(previousClose)
    times.unshift(null)
  }
  return { points: points, times: times, session: parseSession(result.meta) }
}

// The exchange's latest regular session from Yahoo's chart data: { start, end } in
// Unix seconds and `offset`, the exchange's current UTC offset in seconds (summer time
// included). On weekends and holidays it is still the last day that traded. Null if absent.
function parseSession(meta) {
  var period = meta && meta.currentTradingPeriod && meta.currentTradingPeriod.regular
  var offset = meta && meta.gmtoffset
  if (!period || !isFinitePositive(period.start) || !isFinitePositive(period.end) ||
      typeof offset !== "number" || !isFinite(offset) || Math.abs(offset) > 14 * 3600) return null
  var length = period.end - period.start
  if (length <= 0 || length > 86400) return null
  return { start: period.start, end: period.end, offset: offset }
}

// The exchanges on the Clocks tab, in the order they open. Each is read from an index
// that trades there.
var EXCHANGES = [
  { id: "tokyo", name: "Tokyo", venue: "JPX", symbol: "^N225" },
  { id: "london", name: "London", venue: "LSE", symbol: "^FTSE" },
  { id: "frankfurt", name: "Frankfurt", venue: "Xetra", symbol: "^GDAXI" },
  { id: "paris", name: "Paris", venue: "Euronext", symbol: "^FCHI" },
  { id: "warsaw", name: "Warsaw", venue: "GPW", symbol: "WIG20.WA" },
  { id: "newyork", name: "New York", venue: "NYSE · Nasdaq", symbol: "^GSPC" }
]

var DAY_MS = 86400000

// The next weekday after the exchange-local day number `day` (days since 1970).
function nextWeekday(day) {
  do { day++ } while (new Date(day * DAY_MS).getUTCDay() % 6 === 0)
  return day
}

// Where an exchange stands at `now` (ms), from its latest `session` and when that was
// downloaded (`checkedAt`, ms). Returns { state, start, end } with times in ms:
//   "open", "before" (opens later today), "after" (closed for today),
//   "weekend" or "holiday" (start/end: the next expected session, if known),
//   "unknown" (no data, or too old to tell a holiday from a late update).
// A weekday whose session Yahoo still gives as an earlier day, checked after the
// usual opening time, has no session today: a holiday.
function exchangeStatus(session, now, checkedAt) {
  if (!session) return { state: "unknown", start: 0, end: 0 }
  var offset = session.offset * 1000
  var start = session.start * 1000
  var length = session.end * 1000 - start
  var today = Math.floor((now + offset) / DAY_MS)
  var sessionDay = Math.floor((start + offset) / DAY_MS)
  var timeOfDay = start + offset - sessionDay * DAY_MS
  if (sessionDay === today) {
    var end = start + length
    return { state: now < start ? "before" : now < end ? "open" : "after", start: start, end: end }
  }
  var expected = today * DAY_MS + timeOfDay - offset
  var next = nextWeekday(today) * DAY_MS + timeOfDay - offset
  if (new Date(today * DAY_MS).getUTCDay() % 6 === 0)
    return { state: "weekend", start: next, end: next + length }
  if (now < expected) return { state: "before", start: expected, end: expected + length }
  if (checkedAt === undefined || checkedAt < expected) return { state: "unknown", start: 0, end: 0 }
  return { state: "holiday", start: next, end: next + length }
}

function parseCurrencyResponse(raw, provider) {
  if (typeof raw !== "string" || raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var source = "Frankfurter"
  var date = data && data.date
  var ratesData = data && data.rates
  if (provider === "exchange-rate-api") {
    var timestamp = data && data.time_last_update_unix
    if (!data || data.result !== "success" || data.base_code !== "PLN" ||
        !isFinitePositive(timestamp) || timestamp > Date.now() / 1000 + 300) return null
    date = new Date(timestamp * 1000).toISOString().slice(0, 10)
    ratesData = data.rates
    source = "ExchangeRate-API"
  } else if (provider !== undefined && provider !== "frankfurter") {
    return null
  }
  if (!data || (provider !== "exchange-rate-api" && data.base !== "PLN") ||
      !isNotFutureDate(date) || !ratesData) return null
  var rates = []
  for (var i = 0; i < CURRENCIES.length; i++) {
    var currency = CURRENCIES[i]
    var value = ratesData[currency.code]
    if (!isFinitePositive(value)) return null
    rates.push({
      code: currency.code,
      name: currency.name,
      value: value,
      date: date,
      source: source
    })
  }
  return rates
}

// rows are { date, price }, newest first. Invalid rows, and rows that are not
// older than the one before them, are skipped.
function buildQuote(symbol, rows, source) {
  var valid = []
  for (var i = 0; i < rows.length; i++) {
    var row = rows[i]
    if (isNotFutureDate(row.date) && isFinitePositive(row.price) &&
        (valid.length === 0 || row.date < valid[valid.length - 1].date))
      valid.push(row)
  }
  if (valid.length === 0) return null
  return {
    symbol: symbol,
    price: valid[0].price,
    date: valid[0].date,
    changePct: valid.length > 1 ? (valid[0].price / valid[1].price - 1) * 100 : null,
    history: valid.map(function (item) { return item.price }).reverse(),
    historyDates: valid.map(function (item) { return item.date }).reverse(),
    source: source
  }
}

function parseStooqResponse(raw, symbol) {
  if (STOCK_SYMBOLS.indexOf(symbol) === -1 || typeof raw !== "string" ||
      raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var lines = raw.trim().split(/\r?\n/)
  if (lines.length < 2 || lines.length > MAX_HISTORY_ROWS + 1 ||
      lines[0].toLowerCase() !== "date,open,high,low,close,volume") return null
  var rows = lines.slice(1).reverse().map(function (line) {
    var fields = line.split(",")
    return { date: fields[0], price: parseDecimal(fields[4]) }
  })
  return buildQuote(symbol, rows, "Stooq")
}

function parseNasdaqResponse(raw, symbol) {
  if (STOCK_SYMBOLS.indexOf(symbol) === -1 || typeof raw !== "string" ||
      raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  if (!data || !data.data || data.data.symbol !== symbol) return null
  var tableRows = data.data.tradesTable && data.data.tradesTable.rows
  if (!tableRows || tableRows.length === 0 || tableRows.length > MAX_HISTORY_ROWS) return null
  var rows = tableRows.map(function (row) {
    return { date: parseNasdaqDate(row && row.date), price: parseNasdaqPrice(row && row.close) }
  })
  // A bad newest row means we would show an older price as the latest.
  if (!isNotFutureDate(rows[0].date) || !isFinitePositive(rows[0].price)) return null
  return buildQuote(symbol, rows, "Nasdaq")
}

function parseNasdaqDate(value) {
  if (typeof value !== "string" || !/^\d{1,2}\/\d{1,2}\/\d{4}$/.test(value)) return ""
  var parts = value.split("/")
  var iso = parts[2] + "-" + ("0" + parts[0]).slice(-2) + "-" + ("0" + parts[1]).slice(-2)
  return isDate(iso) ? iso : ""
}

// justETF also lists weekends, repeating Friday's price; those days are left out.
function parseJustEtfResponse(raw, symbol) {
  var stock = findStock(symbol)
  if (!stock || !stock.isin || typeof raw !== "string" || raw.length === 0 ||
      raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var rows = justEtfRows(data && data.series, MAX_HISTORY_ROWS)
  if (!rows) return null
  rows = rows.filter(function (row) {
    var day = new Date(row.date + "T00:00:00Z").getUTCDay()
    return isDate(row.date) && day !== 0 && day !== 6
  })
  return buildQuote(symbol, rows.reverse(), "justETF")
}

function parseStockResponse(provider, raw, symbol) {
  if (provider === "nasdaq") return parseNasdaqResponse(raw, symbol)
  if (provider === "stooq") return parseStooqResponse(raw, symbol)
  if (provider === "justetf") return parseJustEtfResponse(raw, symbol)
  if (provider === "yahoo") return parseYahooResponse(raw, symbol)
  return null
}

function parseYahooResponse(raw, symbol) {
  if (STOCK_SYMBOLS.indexOf(symbol) === -1 || typeof raw !== "string" ||
      raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var chart = data && data.chart
  var result = chart && chart.result && chart.result[0]
  var timestamps = result && result.timestamp
  var quotes = result && result.indicators && result.indicators.quote && result.indicators.quote[0]
  var closes = quotes && quotes.close
  if (!timestamps || !closes || timestamps.length > MAX_INTRADAY_POINTS ||
      closes.length !== timestamps.length) return null
  var rows = []
  for (var i = timestamps.length - 1; i >= 0; i--) {
    if (!isFinitePositive(timestamps[i])) continue
    var time = new Date(timestamps[i] * 1000)
    if (isFinite(time.getTime())) rows.push({ date: time.toISOString().slice(0, 10), price: closes[i] })
  }
  return buildQuote(symbol, rows, "Yahoo Finance")
}

function ageInCalendarDays(date, now) {
  if (!isDate(date)) return -1
  var currentDate = now instanceof Date ? now : new Date()
  var currentDay = Date.UTC(currentDate.getUTCFullYear(), currentDate.getUTCMonth(), currentDate.getUTCDate())
  var quotedDay = new Date(date + "T00:00:00Z").getTime()
  return Math.max(0, Math.floor((currentDay - quotedDay) / 86400000))
}

function quoteStatus(date, now) {
  var age = ageInCalendarDays(date, now)
  if (age < 0) return { stale: true, ageDays: -1 }
  return { stale: age > 0, ageDays: age }
}

if (typeof module !== "undefined" && module.exports) {
  module.exports = {
    CURRENCIES: CURRENCIES,
    STOCK_CATALOG: STOCK_CATALOG,
    DEFAULT_WATCHLIST: DEFAULT_WATCHLIST,
    UP_COLOR: UP_COLOR,
    DOWN_COLOR: DOWN_COLOR,
    MAX_WATCHED: MAX_WATCHED,
    sanitizeWatchlist: sanitizeWatchlist,
    toggleWatched: toggleWatched,
    symbolGroup: symbolGroup,
    DEFAULT_COMMODITIES: DEFAULT_COMMODITIES,
    sanitizeCurrencyOrder: sanitizeCurrencyOrder,
    CURRENCY_CODES: CURRENCY_CODES,
    sanitizeBaseCurrency: sanitizeBaseCurrency,
    moveCurrency: moveCurrency,
    crossHistory: crossHistory,
    crossIntraday: crossIntraday,
    compareCurrencies: compareCurrencies,
    rateDecimals: rateDecimals,
    moveItem: moveItem,
    percentChange: percentChange,
    stockProviders: stockProviders,
    stockCurrency: stockCurrency,
    stockLabel: stockLabel,
    curlCommand: curlCommand,
    PRICE_TTL_MS: PRICE_TTL_MS,
    RATE_TTL_MS: RATE_TTL_MS,
    REFRESH_COOLDOWN_MS: REFRESH_COOLDOWN_MS,
    BLOCK_MS: BLOCK_MS,
    isFresh: isFresh,
    EXCHANGES: EXCHANGES,
    parseSession: parseSession,
    exchangeStatus: exchangeStatus,
    displayDate: displayDate,
    displayDates: displayDates,
    weekendStart: weekendStart,
    isRateLimited: isRateLimited,
    urlHost: urlHost,
    currencyHistoryUrl: currencyHistoryUrl,
    intradayUrl: intradayUrl,
    intradayUrls: intradayUrls,
    parseJustEtfIntraday: parseJustEtfIntraday,
    parseJustEtfResponse: parseJustEtfResponse,
    parseStockResponse: parseStockResponse,
    parseDayResponse: parseDayResponse,
    yearUrls: yearUrls,
    parseYearResponse: parseYearResponse,
    isJustEtfUrl: isJustEtfUrl,
    MAX_LARGE_RESPONSE_CHARS: MAX_LARGE_RESPONSE_CHARS,
    parseCurrencyHistory: parseCurrencyHistory,
    parseIntradayResponse: parseIntradayResponse,
    STOCK_SYMBOLS: STOCK_SYMBOLS,
    STOCK_PROVIDERS: STOCK_PROVIDERS,
    CURRENCY_PROVIDERS: CURRENCY_PROVIDERS,
    MAX_RESPONSE_CHARS: MAX_RESPONSE_CHARS,
    isDate: isDate,
    requestUrl: requestUrl,
    isAllowedRequestUrl: isAllowedRequestUrl,
    currencyUrl: currencyUrl,
    isAllowedCurrencyUrl: isAllowedCurrencyUrl,
    parseCurrencyResponse: parseCurrencyResponse,
    parseStooqResponse: parseStooqResponse,
    parseNasdaqResponse: parseNasdaqResponse,
    parseYahooResponse: parseYahooResponse,
    ageInCalendarDays: ageInCalendarDays,
    quoteStatus: quoteStatus
  }
}
