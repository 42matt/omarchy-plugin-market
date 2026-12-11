// Comparing any currency with any other, from rates that are all per 1 PLN.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")

const close = (actual, expected) => assert.ok(Math.abs(actual - expected) < 0.0001, `${actual} != ${expected}`)

describe("crossHistory", () => {
  const history = { dates: ["2026-01-01", "2026-01-02"], EUR: [0.2, 0.25], USD: [0.3, 0.3] }

  test("says how many dollars one euro buys", () => {
    const { points } = MarketData.crossHistory(history, "EUR", "USD")

    close(points[0], 1.5)
    close(points[1], 1.2)
  })

  test("says how many zloty one euro buys", () => {
    assert.deepEqual(MarketData.crossHistory(history, "EUR", "PLN").points, [5, 4])
  })

  test("is empty before the history has loaded", () => {
    assert.deepEqual(MarketData.crossHistory({}, "EUR", "USD").points, [])
  })
})

describe("crossIntraday", () => {
  test("matches prices by time, keeping the last one where a side has none", () => {
    const series = {
      EUR: { points: [2, 2, 4], times: [null, 100, 300] },
      USD: { points: [6, 8, 8], times: [null, 200, 300] }
    }

    assert.deepEqual(MarketData.crossIntraday(series, "EUR", "USD"), {
      points: [3, 3, 4, 2],
      times: [null, 100, 200, 300]
    })
  })

  test("is unknown until both sides have loaded", () => {
    assert.equal(MarketData.crossIntraday({}, "EUR", "PLN"), null)
  })
})

describe("compareCurrencies", () => {
  const flat = [1, 1]
  const all = { EUR: flat, USD: flat, GBP: flat, CHF: flat, JPY: flat, CNY: flat }

  test("lists every currency except the main one", () => {
    const codes = MarketData.compareCurrencies(all, "EUR").map((item) => item.code)

    assert.deepEqual(codes.sort(), ["CHF", "CNY", "GBP", "JPY", "PLN", "USD"])
  })

  test("is negative everywhere when the main currency falls", () => {
    // One zloty buys more euros than before, so the euro fell.
    const comparison = MarketData.compareCurrencies({ ...all, EUR: [1, 1.1] }, "EUR")

    assert.ok(comparison.every((item) => item.change < 0))
    close(comparison[0].change, (1 / 1.1 - 1) * 100)
  })

  test("puts the biggest gain first", () => {
    // The dollar fell, so PLN gained most against it.
    assert.equal(MarketData.compareCurrencies({ ...all, USD: [1, 1.1] }, "PLN")[0].code, "USD")
  })

  test("waits until every currency has data", () => {
    const { CNY, ...missingOne } = all

    assert.deepEqual(MarketData.compareCurrencies(missingOne, "PLN"), [])
  })
})
