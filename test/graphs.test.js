// Data behind the graphs: one month of history, or the latest day.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")
const { daysAgo } = require("./helpers.js")

const RATES = { EUR: 0.22, USD: 0.24, GBP: 0.18, CHF: 0.2, JPY: 39, CNY: 1.6 }

describe("percentChange", () => {
  test("compares the last point with the first", () => {
    assert.ok(Math.abs(MarketData.percentChange([100, 150, 90]) - -10) < 0.001)
  })

  test("is unknown with fewer than two points", () => {
    assert.equal(MarketData.percentChange([100]), null)
  })
})

describe("parseCurrencyHistory", () => {
  const response = (rates) => JSON.stringify({ base: "PLN", rates })

  test("returns each currency's rates, oldest first", () => {
    const history = MarketData.parseCurrencyHistory(response({
      [daysAgo(1)]: { ...RATES, EUR: 0.23 },
      [daysAgo(2)]: RATES
    }))

    assert.deepEqual(history.EUR, [0.22, 0.23])
    assert.deepEqual(history.dates, [daysAgo(2), daysAgo(1)])
  })

  test("rejects history with a missing rate", () => {
    const { EUR, ...withoutEur } = RATES
    const raw = response({ [daysAgo(2)]: RATES, [daysAgo(1)]: withoutEur })

    assert.equal(MarketData.parseCurrencyHistory(raw), null)
  })
})

describe("intradayUrl", () => {
  test("asks for an ETF by its symbol", () => {
    assert.ok(MarketData.intradayUrl("SPY").includes("/chart/SPY?range=1d"))
  })

  test("asks for a currency as a PLN pair", () => {
    assert.ok(MarketData.intradayUrl("EUR").includes("/chart/PLNEUR=X?range=1d"))
  })

  test("returns an empty string for an unknown id", () => {
    assert.equal(MarketData.intradayUrl("EVIL"), "")
  })
})

describe("parseIntradayResponse", () => {
  const response = (symbol, close) => JSON.stringify({
    chart: { result: [{ meta: { symbol }, indicators: { quote: [{ close }] } }] }
  })

  test("returns the prices, skipping gaps", () => {
    const raw = response("SPY", [100, null, 101])

    assert.deepEqual(MarketData.parseIntradayResponse(raw, "SPY").points, [100, 101])
  })

  test("starts the line at the previous close", () => {
    const raw = JSON.stringify({
      chart: { result: [{
        meta: { symbol: "SPY", chartPreviousClose: 99 },
        indicators: { quote: [{ close: [100, 101] }] }
      }] }
    })

    assert.deepEqual(MarketData.parseIntradayResponse(raw, "SPY").points, [99, 100, 101])
  })

  test("keeps each price with its time, skipping gaps in both", () => {
    const raw = JSON.stringify({
      chart: { result: [{
        meta: { symbol: "SPY", chartPreviousClose: 99 },
        timestamp: [1000, 2000, 3000],
        indicators: { quote: [{ close: [100, null, 101] }] }
      }] }
    })

    assert.deepEqual(MarketData.parseIntradayResponse(raw, "SPY"), {
      points: [99, 100, 101],
      times: [null, 1000, 3000]
    })
  })

  test("rejects data for a different symbol than requested", () => {
    assert.equal(MarketData.parseIntradayResponse(response("QQQ", [1, 2]), "SPY"), null)
  })

  test("rejects a single point, which cannot make a line", () => {
    assert.equal(MarketData.parseIntradayResponse(response("SPY", [100]), "SPY"), null)
  })

  test("rejects too many points", () => {
    const raw = response("SPY", Array(201).fill(1))

    assert.equal(MarketData.parseIntradayResponse(raw, "SPY"), null)
  })
})
