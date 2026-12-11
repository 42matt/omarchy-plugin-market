const { describe, test } = require("node:test")
const assert = require("node:assert/strict")
const MarketData = require("../src/MarketData.js")
const { daysAgo } = require("./helpers.js")

const LATEST_DATE = daysAgo(1)
const PREVIOUS_DATE = daysAgo(2)

describe("parseNasdaqResponse", () => {
  // Nasdaq writes dates as M/D/YYYY.
  function toNasdaqDate(isoDate) {
    const [year, month, day] = isoDate.split("-")
    return `${Number(month)}/${Number(day)}/${year}`
  }

  function nasdaqResponse(symbol, rows) {
    return JSON.stringify({ data: { symbol, tradesTable: { rows } } })
  }

  // Newest first, as Nasdaq returns them: the price rose from 100 to 110.
  const rows = [
    { date: toNasdaqDate(LATEST_DATE), close: "$110.00" },
    { date: toNasdaqDate(PREVIOUS_DATE), close: "$100.00" }
  ]

  test("reads the latest close, its date and the source", () => {
    const quote = MarketData.parseNasdaqResponse(nasdaqResponse("SPY", rows), "SPY")

    assert.equal(quote.price, 110)
    assert.equal(quote.date, LATEST_DATE)
    assert.equal(quote.source, "Nasdaq")
  })

  test("calculates the percentage change from the previous close", () => {
    const quote = MarketData.parseNasdaqResponse(nasdaqResponse("SPY", rows), "SPY")

    assert.ok(Math.abs(quote.changePct - 10) < 0.001)
  })

  test("rejects data for a different symbol than requested", () => {
    assert.equal(MarketData.parseNasdaqResponse(nasdaqResponse("QQQ", rows), "SPY"), null)
  })

  test("rejects a price that is not a plain decimal", () => {
    const response = nasdaqResponse("SPY", [{ date: toNasdaqDate(LATEST_DATE), close: "0x1A" }])

    assert.equal(MarketData.parseNasdaqResponse(response, "SPY"), null)
  })

  test("gives no change if the second row is not older", () => {
    const response = nasdaqResponse("SPY", [rows[0], { ...rows[1], date: rows[0].date }])

    assert.equal(MarketData.parseNasdaqResponse(response, "SPY").changePct, null)
  })

  test("rejects an impossible date", () => {
    const response = nasdaqResponse("SPY", [{ date: "13/40/2026", close: "$110.00" }])

    assert.equal(MarketData.parseNasdaqResponse(response, "SPY"), null)
  })
})

describe("parseStooqResponse", () => {
  // Oldest first, as Stooq returns them: the price rose from 100 to 110.
  const csv = [
    "Date,Open,High,Low,Close,Volume",
    `${PREVIOUS_DATE},99,101,98,100,10`,
    `${LATEST_DATE},109,111,108,110,10`
  ].join("\n")

  test("takes the date from the last row", () => {
    const quote = MarketData.parseStooqResponse(csv, "SPY")

    assert.equal(quote.date, LATEST_DATE)
  })

  test("calculates the percentage change from the previous close", () => {
    const quote = MarketData.parseStooqResponse(csv, "SPY")

    assert.ok(Math.abs(quote.changePct - 10) < 0.001)
  })

  test("rejects a price that is not a plain decimal", () => {
    const response = `Date,Open,High,Low,Close,Volume\n${LATEST_DATE},1,1,1,0x1A,10`

    assert.equal(MarketData.parseStooqResponse(response, "SPY"), null)
  })

  test("gives no change if the earlier row is not older", () => {
    const response = [
      "Date,Open,High,Low,Close,Volume",
      `${LATEST_DATE},99,101,98,100,10`,
      `${LATEST_DATE},109,111,108,110,10`
    ].join("\n")

    assert.equal(MarketData.parseStooqResponse(response, "SPY").changePct, null)
  })

  test("rejects HTML in place of CSV", () => {
    const html = "<img src='https://evil.example'>"

    assert.equal(MarketData.parseStooqResponse(html, "SPY"), null)
  })
})

describe("parseYahooResponse", () => {
  const toTimestamp = (isoDate) => Date.parse(isoDate + "T12:00:00Z") / 1000

  function yahooResponse(timestamps, close) {
    return JSON.stringify({
      chart: { result: [{ timestamp: timestamps, indicators: { quote: [{ close }] } }] }
    })
  }

  // Oldest first, as Yahoo returns them.
  const timestamps = [toTimestamp(PREVIOUS_DATE), toTimestamp(LATEST_DATE)]

  test("reads the latest close and the change from the previous one", () => {
    const quote = MarketData.parseYahooResponse(yahooResponse(timestamps, [100, 110]), "SPY")

    assert.equal(quote.price, 110)
    assert.equal(quote.date, LATEST_DATE)
    assert.ok(Math.abs(quote.changePct - 10) < 0.001)
  })

  test("takes the last bar of each day when there are several", () => {
    const sameDay = (isoDate, hour) => Date.parse(`${isoDate}T${hour}:00:00Z`) / 1000
    const bars = [
      sameDay(PREVIOUS_DATE, "09"), sameDay(PREVIOUS_DATE, "15"),
      sameDay(LATEST_DATE, "09"), sameDay(LATEST_DATE, "15")
    ]
    const quote = MarketData.parseYahooResponse(yahooResponse(bars, [90, 100, 105, 110]), "WIG20.WA")

    assert.deepEqual(quote.history, [100, 110])
    assert.deepEqual(quote.historyDates, [PREVIOUS_DATE, LATEST_DATE])
  })

  test("rejects prices that are not numbers", () => {
    const response = yahooResponse(timestamps, ["100", true])

    assert.equal(MarketData.parseYahooResponse(response, "SPY"), null)
  })

  test("skips a row with a missing timestamp", () => {
    const response = yahooResponse([null, timestamps[1]], [100, 110])

    assert.equal(MarketData.parseYahooResponse(response, "SPY").changePct, null)
  })

  test("gives no change if the earlier row is not older", () => {
    const response = yahooResponse([timestamps[1], timestamps[1]], [100, 110])

    assert.equal(MarketData.parseYahooResponse(response, "SPY").changePct, null)
  })
})
