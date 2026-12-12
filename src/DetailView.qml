import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// One instrument's graph, large: a 1D / 1M / 1Y switch, prices on the left, dates
// along the bottom, and the start, high and low. `itemId` is a symbol, or a pair
// like "PLN/EUR".
Column {
  id: root

  required property var market
  required property var strings
  property string itemId: ""
  property color foreground: "white"
  property string range: "1M"

  signal closed()

  readonly property color muted: Qt.darker(foreground, 1.35)
  readonly property var pair: itemId.indexOf("/") !== -1 ? itemId.split("/") : null
  readonly property var stock: pair ? null : MarketData.findStock(itemId)
  readonly property var quote: pair ? null : market.stockQuote(itemId)
  readonly property bool hasPrice: !!quote && !quote.error
  readonly property real rate: pair ? market.ratesPerPln[pair[1]] / market.ratesPerPln[pair[0]] : 0
  readonly property int decimals: pair ? MarketData.rateDecimals(rate) : 2

  // { points, labels, times }: labels for the hover box, times or dates for the axis.
  readonly property var series: {
    var points = []
    var axis = []
    var labels = []
    if (range === "1D") {
      var day = pair ? MarketData.crossIntraday(market.intradaySeries, pair[0], pair[1])
                     : market.intradaySeries[itemId]
      if (day) {
        points = day.points
        axis = day.times
        labels = timeLabels(day.times, "d MMM HH:mm")
      }
    } else if (range === "1M") {
      var month = pair ? MarketData.crossHistory(market.currencyHistory, pair[0], pair[1])
        : { points: hasPrice ? quote.history || [] : [], dates: hasPrice ? quote.historyDates || [] : [] }
      points = month.points
      axis = month.dates
      labels = MarketData.displayDates(month.dates)
    } else {
      var year = market.yearSeries[itemId]
      if (year) {
        points = year.points
        axis = year.dates
        labels = MarketData.displayDates(year.dates)
      }
    }
    return { points: points, axis: axis, labels: labels }
  }
  readonly property var points: series.points
  readonly property bool drawable: points.length > 1
  readonly property real low: drawable ? Math.min.apply(null, points) : 0
  readonly property real high: drawable ? Math.max.apply(null, points) : 0

  function timeLabels(times, format) {
    var locale = Qt.locale(Commons.I18n.formatLocale)
    return (times || []).map(function (time) {
      return time === null ? strings.t("graph.previousClose")
        : new Date(time * 1000).toLocaleString(locale, format)
    })
  }

  // What the bottom axis says at one point: a time for 1D, a date otherwise.
  function axisLabel(index) {
    var value = series.axis[index]
    if (value === null || value === undefined) return ""
    var locale = Qt.locale(Commons.I18n.formatLocale)
    if (range === "1D") return new Date(value * 1000).toLocaleString(locale, "HH:mm")
    return new Date(value + "T12:00:00").toLocaleString(locale, range === "1Y" ? "MMM yy" : "d MMM")
  }

  function number(value) {
    return market.formatted(value, decimals)
  }

  function load() {
    if (itemId !== "") market.fetchDetail(itemId, range)
  }

  onItemIdChanged: load()
  onRangeChanged: load()

  spacing: Style.space(8)

  Item {
    width: parent.width
    height: back.implicitHeight

    LinkLabel {
      id: back
      text: "󰁍 " + root.strings.t("detail.back")
      color: Commons.Color.accent
      onClicked: root.closed()
    }

    Row {
      anchors.right: parent.right
      spacing: Style.space(12)

      // The day a 1D graph shows, set apart from the switch.
      Label {
        readonly property var times: root.range === "1D" ? root.series.axis.filter(function (time) { return time !== null }) : []
        visible: times.length > 0
        rightPadding: Style.space(10)
        text: times.length > 0
          ? new Date(times[times.length - 1] * 1000).toLocaleString(Qt.locale(Commons.I18n.formatLocale), "ddd d MMM yyyy")
          : ""
        color: root.muted
      }

      Repeater {
        model: ["1D", "1M", "1Y"]
        delegate: LinkLabel {
          required property string modelData
          text: modelData
          color: root.range === modelData ? Commons.Color.accent : root.muted
          font.bold: root.range === modelData
          active: root.range !== modelData
          onClicked: root.range = modelData
        }
      }
    }
  }

  Item {
    width: parent.width
    height: title.implicitHeight

    Label {
      id: title
      text: root.pair ? root.itemId : MarketData.stockLabel(root.itemId)
      color: root.foreground
      font.bold: true
      font.pixelSize: Style.font.subtitle
    }
    Label {
      anchors.right: parent.right
      anchors.baseline: title.baseline
      text: root.stock ? root.stock.name + (root.hasPrice ? " · " + root.quote.source : "") : ""
      color: root.muted
      font.pixelSize: Style.font.caption
    }
  }

  Item {
    width: parent.width
    height: price.implicitHeight

    Label {
      id: price
      text: root.pair
        ? (isFinite(root.rate) && root.rate > 0 ? root.number(root.rate) : "")
        : root.hasPrice ? (root.number(root.quote.price) + " " + MarketData.stockCurrency(root.itemId)).trim() : ""
      color: root.foreground
    }
    Label {
      readonly property var change: MarketData.percentChange(root.points)
      anchors.right: parent.right
      anchors.baseline: price.baseline
      visible: change !== null
      text: change === null ? "" : (change >= 0 ? "+" : "") + root.market.formatted(change, 2) + "% · " + root.range
      color: change !== null && change >= 0 ? MarketData.UP_COLOR : MarketData.DOWN_COLOR
      font.bold: true
    }
  }

  // The graph with its price scale on the left; room above it for the hover box.
  Item {
    id: chartArea
    readonly property real gutter: Style.space(64)
    width: parent.width
    height: Style.space(220)

    Repeater {
      // Four prices from high to low, at the heights the graph draws them.
      model: root.drawable && root.high > root.low ? 4 : (root.drawable ? 1 : 0)
      delegate: Item {
        required property int index
        readonly property real level: root.high > root.low ? 1 - index / 3 : 0.5
        readonly property real lineY: chart.y + 2 + (1 - level) * (chart.height - 4)

        Label {
          x: 0
          y: parent.lineY - height / 2
          width: chartArea.gutter - Style.space(8)
          horizontalAlignment: Text.AlignRight
          text: root.number(root.low + (root.high - root.low) * parent.level)
          color: root.muted
          font.pixelSize: Style.font.caption
        }
        Rectangle {
          x: chartArea.gutter
          y: Math.round(parent.lineY)
          width: chartArea.width - chartArea.gutter
          height: 1
          color: root.foreground
          opacity: 0.08
        }
      }
    }

    Sparkline {
      id: chart
      x: chartArea.gutter
      y: Style.space(28)
      width: parent.width - chartArea.gutter
      height: parent.height - y
      points: root.points
      labels: root.series.labels
      decimals: root.decimals
      foreground: root.foreground
    }

    Label {
      anchors.centerIn: chart
      visible: !root.drawable
      text: root.market.loading ? root.strings.t("data.loading") : root.strings.t("detail.noData")
      color: root.muted
      font.pixelSize: Style.font.caption
    }
  }

  // Dates along the bottom, under the points they belong to.
  Item {
    width: parent.width
    height: axisProbe.implicitHeight
    visible: root.drawable

    Label { id: axisProbe; visible: false; text: "0"; font.pixelSize: Style.font.caption }

    Repeater {
      model: root.drawable ? 5 : 0
      delegate: Label {
        required property int index
        readonly property int count: root.points.length
        // The 1D graph starts at the previous close, which has no time; skip it.
        readonly property int point: {
          var i = Math.round(index * (count - 1) / 4)
          return root.axisLabel(i) === "" && i + 1 < count ? i + 1 : i
        }
        readonly property real pointX: chart.x + chart.sideMargin +
          point * (chart.width - 2 * chart.sideMargin) / Math.max(1, count - 1)
        x: Math.max(chart.x, Math.min(parent.width - implicitWidth, pointX - implicitWidth / 2))
        text: root.axisLabel(point)
        color: root.muted
        font.pixelSize: Style.font.caption
      }
    }
  }

  Row {
    spacing: Style.space(14)
    visible: root.drawable

    Label {
      text: root.strings.t("detail.start").arg(root.drawable ? root.number(root.points[0]) : "")
      color: root.foreground
      font.pixelSize: Style.font.caption
    }
    Label {
      text: root.strings.t("detail.high").arg(root.number(root.high))
      color: root.foreground
      font.pixelSize: Style.font.caption
    }
    Label {
      text: root.strings.t("detail.low").arg(root.number(root.low))
      color: root.foreground
      font.pixelSize: Style.font.caption
    }
  }

  Label {
    visible: root.range === "1Y"
    width: parent.width
    wrapMode: Text.Wrap
    text: root.strings.t("detail.yearNote")
    color: root.muted
    font.pixelSize: Style.font.caption
  }
}
