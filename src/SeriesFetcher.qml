import QtQuick
import Quickshell.Io
import "MarketData.js" as MarketData

// Downloads graph data one URL at a time. `received` gets an empty string on failure.
Item {
  id: root

  property var queue: []
  property var current: null
  readonly property bool busy: current !== null

  signal received(string key, string raw)

  // A key that is already waiting or running is not queued twice.
  function request(key, url) {
    if (!url || (current && current.key === key)) return
    if (queue.some(function (job) { return job.key === key })) return
    queue = queue.concat([{ key: key, url: url }])
    next()
  }

  function next() {
    if (current || queue.length === 0) return
    current = queue[0]
    queue = queue.slice(1)
    process.command = MarketData.curlCommand(current.url)
    process.running = true
  }

  Process {
    id: process
    stdout: StdioCollector { id: output; waitForEnd: true }
    onExited: function (exitCode) {
      var job = root.current
      root.current = null
      root.received(job.key, exitCode === 0 ? String(output.text || "") : "")
      Qt.callLater(root.next)
    }
  }
}
