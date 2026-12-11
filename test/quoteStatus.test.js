// A quote is "stale" (shown in red) when it is dated before today.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")
const { daysAgo } = require("./helpers.js")

describe("quoteStatus", () => {
  const today = daysAgo(0)
  const noonToday = new Date(today + "T12:00:00Z")

  test("a quote from today is fresh", () => {
    assert.deepEqual(MarketData.quoteStatus(today, noonToday), { stale: false, ageDays: 0 })
  })

  test("a quote from two days ago is stale", () => {
    assert.deepEqual(MarketData.quoteStatus(daysAgo(2), noonToday), { stale: true, ageDays: 2 })
  })

  test("a quote with an invalid date is stale", () => {
    assert.equal(MarketData.quoteStatus("not-a-date").stale, true)
  })
})
