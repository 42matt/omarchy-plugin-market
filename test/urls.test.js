// Only fixed endpoints, known providers and known symbols may ever be requested.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")
const { daysAgo } = require("./helpers.js")

describe("requestUrl (ETF prices)", () => {
  test("builds a Nasdaq URL for a known symbol", () => {
    const url = MarketData.requestUrl("nasdaq", "SPY", daysAgo(0))

    assert.ok(url.startsWith("https://api.nasdaq.com/api/quote/SPY/"))
  })

  test("returns an empty string for an unknown provider", () => {
    assert.equal(MarketData.requestUrl("malicious", "SPY"), "")
  })

  test("returns an empty string for a symbol with injected shell text", () => {
    assert.equal(MarketData.requestUrl("nasdaq", "SPY;curl evil", daysAgo(0)), "")
  })
})

describe("isAllowedRequestUrl (ETF prices)", () => {
  test("rejects a foreign URL", () => {
    assert.equal(MarketData.isAllowedRequestUrl("https://evil.example/", "nasdaq", "SPY"), false)
  })
})

describe("isAllowedCurrencyUrl (exchange rates)", () => {
  test("accepts the provider's own URL", () => {
    const url = MarketData.currencyUrl("exchange-rate-api")

    assert.equal(MarketData.isAllowedCurrencyUrl(url, "exchange-rate-api"), true)
  })

  test("rejects a foreign URL", () => {
    assert.equal(MarketData.isAllowedCurrencyUrl("https://evil.example/"), false)
  })
})
