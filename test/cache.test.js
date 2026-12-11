// Reusing downloaded data, and backing off when a source says we ask too often.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")

const NOW = 1_000_000_000
const MINUTE = 60 * 1000

describe("isFresh", () => {
  test("reuses a price for five minutes", () => {
    assert.equal(MarketData.isFresh(NOW - 4 * MINUTE, MarketData.PRICE_TTL_MS, NOW), true)
    assert.equal(MarketData.isFresh(NOW - 5 * MINUTE, MarketData.PRICE_TTL_MS, NOW), false)
  })

  test("reuses exchange rates for an hour", () => {
    assert.equal(MarketData.isFresh(NOW - 59 * MINUTE, MarketData.RATE_TTL_MS, NOW), true)
    assert.equal(MarketData.isFresh(NOW - 60 * MINUTE, MarketData.RATE_TTL_MS, NOW), false)
  })

  test("treats data never downloaded as out of date", () => {
    assert.equal(MarketData.isFresh(undefined, MarketData.PRICE_TTL_MS, NOW), false)
  })
})

describe("isRateLimited", () => {
  test("recognises curl's message for HTTP 429", () => {
    assert.equal(MarketData.isRateLimited("curl: (22) The requested URL returned error: 429\n"), true)
  })

  test("ignores other failures", () => {
    assert.equal(MarketData.isRateLimited("curl: (22) The requested URL returned error: 404"), false)
    assert.equal(MarketData.isRateLimited("curl: (28) Operation timed out"), false)
    assert.equal(MarketData.isRateLimited(""), false)
  })
})

describe("urlHost", () => {
  test("gives the host, so a block covers every request to it", () => {
    assert.equal(MarketData.urlHost(MarketData.intradayUrl("SPY")), "query1.finance.yahoo.com")
  })
})
