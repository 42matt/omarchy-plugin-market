// Changing the order of rows by dragging them.
const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")

describe("moveItem", () => {
  test("moves an item down", () => {
    assert.deepEqual(MarketData.moveItem(["a", "b", "c"], 0, 2), ["b", "c", "a"])
  })

  test("moves an item up", () => {
    assert.deepEqual(MarketData.moveItem(["a", "b", "c"], 2, 0), ["c", "a", "b"])
  })

  test("ignores a position outside the list", () => {
    assert.deepEqual(MarketData.moveItem(["a", "b"], 0, 5), ["a", "b"])
  })
})

describe("sanitizeCurrencyOrder", () => {
  test("uses the standard order when nothing is saved", () => {
    assert.deepEqual(MarketData.sanitizeCurrencyOrder(undefined), ["EUR", "USD", "GBP", "CHF", "JPY", "CNY"])
  })

  test("keeps the saved order and adds the currencies it misses", () => {
    assert.deepEqual(MarketData.sanitizeCurrencyOrder(["JPY", "USD"]), ["JPY", "USD", "EUR", "GBP", "CHF", "CNY"])
  })

  test("drops unknown codes and duplicates", () => {
    assert.deepEqual(MarketData.sanitizeCurrencyOrder(["CNY", "XXX", "CNY"])[1], "EUR")
  })
})
