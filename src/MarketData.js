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

var ETF_SYMBOLS = ["SPY", "QQQ", "VT"]
var ETF_PROVIDERS = ["nasdaq", "stooq", "yahoo"]
var CURRENCY_PROVIDERS = ["frankfurter", "exchange-rate-api"]
var MAX_RESPONSE_CHARS = 32768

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

function requestUrl(provider, symbol, today) {
  if (ETF_SYMBOLS.indexOf(symbol) === -1) return ""
  var endDate = isDate(today) ? today : new Date().toISOString().slice(0, 10)
  var start = new Date(endDate + "T00:00:00Z")
  start.setUTCDate(start.getUTCDate() - 10)
  var startDate = start.toISOString().slice(0, 10)
  if (provider === "nasdaq")
    return "https://api.nasdaq.com/api/quote/" + symbol + "/historical?assetclass=etf&fromdate=" +
      startDate + "&todate=" + endDate + "&limit=20"
  if (provider === "stooq") {
    return "https://stooq.com/q/d/l/?s=" + symbol.toLowerCase() + ".us&i=d&d1=" +
      startDate.replace(/-/g, "") + "&d2=" + endDate.replace(/-/g, "")
  }
  if (provider === "yahoo")
    return "https://query1.finance.yahoo.com/v8/finance/chart/" + symbol + "?range=5d&interval=1d"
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

function parseStooqResponse(raw, symbol) {
  if (ETF_SYMBOLS.indexOf(symbol) === -1 || typeof raw !== "string" ||
      raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var lines = raw.trim().split(/\r?\n/)
  if (lines.length < 2 || lines.length > 20 ||
      lines[0].toLowerCase() !== "date,open,high,low,close,volume") return null
  var latest = null
  var previous = null
  for (var i = lines.length - 1; i > 0; i--) {
    var fields = lines[i].split(",")
    if (fields.length < 5) continue
    var date = fields[0]
    var close = parseDecimal(fields[4])
    if (isNotFutureDate(date) && isFinitePositive(close)) {
      if (!latest) latest = { price: close, date: date }
      else if (date < latest.date) {
        previous = close
        break
      }
    }
  }
  if (!latest) return null
  return {
    symbol: symbol,
    price: latest.price,
    date: latest.date,
    changePct: isFinitePositive(previous) ? (latest.price / previous - 1) * 100 : null,
    source: "Stooq"
  }
}

function parseNasdaqResponse(raw, symbol) {
  if (ETF_SYMBOLS.indexOf(symbol) === -1 || typeof raw !== "string" ||
      raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  if (!data || !data.data || data.data.symbol !== symbol) return null
  var rows = data.data.tradesTable && data.data.tradesTable.rows
  if (!rows || rows.length === 0 || rows.length > 20 || !rows[0]) return null
  var latestDate = parseNasdaqDate(rows[0].date)
  var latestPrice = parseNasdaqPrice(rows[0].close)
  if (!isNotFutureDate(latestDate) || !isFinitePositive(latestPrice)) return null
  var previousPrice = null
  if (rows.length > 1 && rows[1]) {
    var previousDate = parseNasdaqDate(rows[1].date)
    if (previousDate && previousDate < latestDate)
      previousPrice = parseNasdaqPrice(rows[1].close)
  }
  return {
    symbol: symbol,
    price: latestPrice,
    date: latestDate,
    changePct: isFinitePositive(previousPrice) ? (latestPrice / previousPrice - 1) * 100 : null,
    source: "Nasdaq"
  }
}

function parseNasdaqDate(value) {
  if (typeof value !== "string" || !/^\d{1,2}\/\d{1,2}\/\d{4}$/.test(value)) return ""
  var parts = value.split("/")
  var iso = parts[2] + "-" + ("0" + parts[0]).slice(-2) + "-" + ("0" + parts[1]).slice(-2)
  return isDate(iso) ? iso : ""
}

function parseYahooResponse(raw, symbol) {
  if (ETF_SYMBOLS.indexOf(symbol) === -1 || typeof raw !== "string" ||
      raw.length === 0 || raw.length > MAX_RESPONSE_CHARS) return null
  var data
  try { data = JSON.parse(raw) } catch (error) { return null }
  var chart = data && data.chart
  var result = chart && chart.result && chart.result[0]
  var timestamps = result && result.timestamp
  var quotes = result && result.indicators && result.indicators.quote && result.indicators.quote[0]
  var closes = quotes && quotes.close
  if (!timestamps || !closes || timestamps.length > 10 || closes.length !== timestamps.length) return null
  var latest = null
  var previous = null
  for (var i = timestamps.length - 1; i >= 0; i--) {
    var close = closes[i]
    if (!isFinitePositive(close) || !isFinitePositive(timestamps[i])) continue
    var time = new Date(timestamps[i] * 1000)
    if (!isFinite(time.getTime())) continue
    var date = time.toISOString().slice(0, 10)
    if (!isNotFutureDate(date)) continue
    if (latest === null) latest = { price: close, date: date }
    else if (date < latest.date) {
      previous = close
      break
    }
  }
  if (latest === null) return null
  return {
    symbol: symbol,
    price: latest.price,
    date: latest.date,
    changePct: isFinitePositive(previous) ? (latest.price / previous - 1) * 100 : null,
    source: "Yahoo Finance"
  }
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
    ETF_SYMBOLS: ETF_SYMBOLS,
    ETF_PROVIDERS: ETF_PROVIDERS,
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
