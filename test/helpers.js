// Shared fixtures. Dates are relative to now because the parsers reject future dates.
const DAY_MS = 86400000

function daysAgo(days) {
  return new Date(Date.now() - days * DAY_MS).toISOString().slice(0, 10)
}

module.exports = { daysAgo }
