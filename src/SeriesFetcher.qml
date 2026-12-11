import QtQuick
import Quickshell.Io
import "MarketData.js" as MarketData

// Downloads graph data one URL at a time. `received` gets an empty string on failure,
// along with curl's error message.
Item {
  id: root

  property var queue: []
  property var current: null
  readonly property bool busy: current !== null
  // Set to a function that says whether a URL's source must be left alone for now.
  property var isBlocked: null

  signal received(string key, string raw, string errorText, string url)

  // A key that is already waiting or running is not queued twice.
  function request(key, url) {
    if (!url || (current && current.key === key)) return
    if (queue.some(function (job) { return job.key === key })) return
    queue = queue.concat([{ key: key, url: url }])
    next()
  }

  function next() {
    if (current) return
    // A source can become blocked while its requests are still waiting.
    if (isBlocked) queue = queue.filter(function (job) { return !isBlocked(job.url) })
    if (queue.length === 0) return
    current = queue[0]
    queue = queue.slice(1)
    process.command = MarketData.curlCommand(current.url)
    process.running = true
  }

  Process {
    id: process
    stdout: StdioCollector { id: output; waitForEnd: true }
    stderr: StdioCollector { id: errors; waitForEnd: true }
    onExited: function (exitCode) {
      var job = root.current
      root.current = null
      root.received(job.key, exitCode === 0 ? String(output.text || "") : "",
                    String(errors.text || ""), job.url)
      Qt.callLater(root.next)
    }
  }
}
