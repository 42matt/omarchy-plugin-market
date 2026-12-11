const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")
const { daysAgo } = require("./helpers.js")

const RATES = { EUR: 0.22, USD: 0.24, GBP: 0.18, CHF: 0.2, JPY: 39, CNY: 1.6 }

// A valid response from each provider; pass overrides to break one field.
function frankfurterResponse(overrides) {
  return JSON.stringify({ base: "PLN", date: daysAgo(1), rates: RATES, ...overrides })
}

function exchangeRateApiResponse(overrides) {
  return JSON.stringify({
    result: "success",
    base_code: "PLN",
    time_last_update_unix: Math.floor(Date.now() / 1000),
    rates: RATES,
    ...overrides
  })
}

describe("parseCurrencyResponse: Frankfurter (default provider)", () => {
  test("returns one entry for each of the six currencies", () => {
    const rates = MarketData.parseCurrencyResponse(frankfurterResponse())

    assert.deepEqual(rates.map((rate) => rate.code), ["EUR", "USD", "GBP", "CHF", "JPY", "CNY"])
  })

  test("rejects rates that are not based on PLN", () => {
    const response = frankfurterResponse({ base: "USD" })

    assert.equal(MarketData.parseCurrencyResponse(response), null)
  })

  test("rejects the whole response if any rate is not a number", () => {
    const response = frankfurterResponse({ rates: { ...RATES, JPY: "not-a-rate" } })

    assert.equal(MarketData.parseCurrencyResponse(response), null)
  })

  for (const [label, value] of [["a numeric string", "0.22"], ["a boolean", true], ["an array", [5]]]) {
    test(`rejects a rate given as ${label}`, () => {
      const response = frankfurterResponse({ rates: { ...RATES, EUR: value } })

      assert.equal(MarketData.parseCurrencyResponse(response), null)
    })
  }

  test("rejects a response over the size limit", () => {
    const response = "x".repeat(MarketData.MAX_RESPONSE_CHARS + 1)

    assert.equal(MarketData.parseCurrencyResponse(response), null)
  })
})

describe("parseCurrencyResponse: ExchangeRate-API", () => {
  test("labels the rates with their source", () => {
    const rates = MarketData.parseCurrencyResponse(exchangeRateApiResponse(), "exchange-rate-api")

    assert.equal(rates[0].source, "ExchangeRate-API")
  })

  test("rejects an update time given as a string", () => {
    const now = String(Math.floor(Date.now() / 1000))
    const response = exchangeRateApiResponse({ time_last_update_unix: now })

    assert.equal(MarketData.parseCurrencyResponse(response, "exchange-rate-api"), null)
  })

  test("rejects an update time in the future", () => {
    const oneHourFromNow = Math.floor(Date.now() / 1000) + 3600
    const response = exchangeRateApiResponse({ time_last_update_unix: oneHourFromNow })

    assert.equal(MarketData.parseCurrencyResponse(response, "exchange-rate-api"), null)
  })
})
