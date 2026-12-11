// The user's starred stocks: known symbols only, at most ten.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")

const TEN = ["SPY", "QQQ", "VT", "VOO", "VTI", "DIA", "IWM", "VEA", "VWO", "VGK"]

describe("sanitizeWatchlist", () => {
  test("uses the default list when nothing is saved", () => {
    assert.deepEqual(MarketData.sanitizeWatchlist(undefined), MarketData.DEFAULT_WATCHLIST)
  })

  test("keeps an empty list empty", () => {
    assert.deepEqual(MarketData.sanitizeWatchlist([]), [])
  })

  test("drops unknown symbols and duplicates", () => {
    assert.deepEqual(MarketData.sanitizeWatchlist(["SPY", "EVIL;rm", "SPY", "VT"]), ["SPY", "VT"])
  })

  test("keeps at most ten symbols", () => {
    assert.deepEqual(MarketData.sanitizeWatchlist([...TEN, "GLD"]), TEN)
  })
})

describe("stockProviders", () => {
  test("asks only Yahoo for the Amsterdam-listed SWRD.AS", () => {
    assert.deepEqual(MarketData.stockProviders("SWRD.AS"), ["yahoo"])
    assert.equal(MarketData.requestUrl("nasdaq", "SWRD.AS"), "")
  })

  test("tries Nasdaq first for a US fund", () => {
    assert.equal(MarketData.stockProviders("SPY")[0], "nasdaq")
  })
})

describe("default watchlist", () => {
  test("has the US, UK, German and Warsaw indexes, and SWRD", () => {
    assert.deepEqual(
      MarketData.sanitizeWatchlist(undefined).map(MarketData.stockLabel),
      ["S&P 500", "FTSE 100", "DAX", "WIG20", "SWRD.AS"]
    )
  })
})

describe("stockCurrency", () => {
  test("gives indexes no currency", () => {
    assert.equal(MarketData.stockCurrency("^GSPC"), "")
  })

  test("prices SWRD.AS in euros and US funds in dollars", () => {
    assert.equal(MarketData.stockCurrency("SWRD.AS"), "EUR")
    assert.equal(MarketData.stockCurrency("SPY"), "USD")
  })
})

describe("toggleWatched", () => {
  test("stars a new symbol", () => {
    assert.deepEqual(MarketData.toggleWatched(["SPY"], "GLD"), ["SPY", "GLD"])
  })

  test("unstars a starred symbol", () => {
    assert.deepEqual(MarketData.toggleWatched(["SPY", "GLD"], "SPY"), ["GLD"])
  })

  test("does not add an eleventh symbol", () => {
    assert.deepEqual(MarketData.toggleWatched(TEN, "GLD"), TEN)
  })

  test("ignores an unknown symbol", () => {
    assert.deepEqual(MarketData.toggleWatched(["SPY"], "NOPE"), ["SPY"])
  })
})
