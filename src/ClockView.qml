import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MarketData.js" as MarketData

// The Clocks tab: whether each major exchange is open, with today's session drawn on a
// bar for your local day and a marker at the current time.
Column {
  id: root

  required property var market
  required property var strings
  property color foreground: "white"

  readonly property color muted: Qt.darker(foreground, 1.35)
  readonly property real barHeight: Style.space(8)
  // Your local midnight today, and the day's length, for placing times on the bars.
  readonly property double midnight: {
    var date = new Date(market.now)
    date.setHours(0, 0, 0, 0)
    return date.getTime()
  }
  readonly property double dayLength: 86400000

  function clock(time, withDay) {
    return new Date(time).toLocaleString(Qt.locale(Commons.I18n.formatLocale), withDay ? "ddd HH:mm" : "HH:mm")
  }

  // "2h 10m" or "45m" until `time`.
  function until(time) {
    var minutes = Math.max(0, Math.ceil((time - market.now) / 60000))
    var hours = Math.floor(minutes / 60)
    return hours > 0 ? strings.t("clock.hoursMinutes").arg(hours).arg(minutes % 60)
      : strings.t("clock.minutes").arg(minutes)
  }

  function statusText(status) {
    if (status.state === "open") return strings.t("clock.open").arg(until(status.end))
    if (status.state === "before") return strings.t("clock.opensToday").arg(clock(status.start)).arg(until(status.start))
    if (status.state === "after") return strings.t("clock.closedToday").arg(clock(status.start)).arg(clock(status.end))
    if (status.state === "weekend") return strings.t("clock.weekend").arg(clock(status.start, true))
    if (status.state === "holiday") return strings.t("clock.holiday")
    return market.loading ? strings.t("data.loading") : strings.t("data.unavailable")
  }

  // Where a time falls on a bar, from 0 (midnight) to 1 (the next midnight).
  function position(time) {
    return Math.max(0, Math.min(1, (time - midnight) / dayLength))
  }

  spacing: Style.space(10)

  Repeater {
    model: MarketData.EXCHANGES

    delegate: Column {
      id: row
      required property var modelData
      readonly property var status: root.market.exchangeStatus(modelData)
      readonly property bool isOpen: status.state === "open"
      // Only a session that falls on today is drawn.
      readonly property bool drawsSession: ["open", "before", "after"].indexOf(status.state) !== -1

      width: root.width
      spacing: Style.space(5)

      Item {
        width: parent.width
        height: name.implicitHeight

        Row {
          spacing: Style.space(6)

          Label {
            id: name
            text: row.modelData.name
            color: root.foreground
            font.bold: true
          }
          Label {
            anchors.baseline: name.baseline
            text: row.modelData.venue
            color: root.muted
            font.pixelSize: Style.font.caption
          }
        }

        Label {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: root.statusText(row.status)
          color: row.isOpen ? MarketData.UP_COLOR : row.status.state === "holiday" ? MarketData.DOWN_COLOR : root.muted
          font.bold: row.isOpen
          font.pixelSize: Style.font.caption
        }
      }

      // Today, midnight to midnight in your time zone.
      Item {
        width: parent.width
        height: root.barHeight

        Rectangle {
          anchors.fill: parent
          radius: height / 2
          color: Qt.alpha(root.foreground, 0.08)
        }

        Rectangle {
          visible: row.drawsSession
          x: root.position(row.status.start) * parent.width
          width: Math.max(2, (root.position(row.status.end) - root.position(row.status.start)) * parent.width)
          height: parent.height
          radius: height / 2
          color: row.isOpen ? MarketData.UP_COLOR : Qt.alpha(root.foreground, row.status.state === "after" ? 0.25 : 0.45)
        }

        // Now.
        Rectangle {
          x: Math.round(root.position(root.market.now) * parent.width - width / 2)
          y: -Style.space(2)
          width: 2
          height: parent.height + Style.space(4)
          radius: 1
          color: Commons.Color.accent
        }
      }
    }
  }

  // The hours under the bars, and the current time under the now line. An hour
  // label that the current time would cover is hidden.
  Item {
    id: scale
    width: parent.width
    height: nowLabel.implicitHeight
    readonly property real nowX: root.position(root.market.now) * width

    Repeater {
      model: [0, 6, 12, 18, 24]
      delegate: Label {
        required property int modelData
        readonly property real at: modelData / 24 * parent.width
        x: Math.max(0, Math.min(parent.width - implicitWidth, at - implicitWidth / 2))
        visible: x + implicitWidth < nowLabel.x - Style.space(6) || x > nowLabel.x + nowLabel.implicitWidth + Style.space(6)
        text: (modelData < 10 ? "0" : "") + modelData + ":00"
        color: root.muted
        font.pixelSize: Style.font.caption
      }
    }

    Label {
      id: nowLabel
      x: Math.max(0, Math.min(parent.width - implicitWidth, scale.nowX - implicitWidth / 2))
      text: new Date(root.market.now).toLocaleString(Qt.locale(Commons.I18n.formatLocale), "HH:mm:ss")
      color: Commons.Color.accent
      font.bold: true
      font.pixelSize: Style.font.caption
    }
  }

  Label {
    width: parent.width
    wrapMode: Text.Wrap
    text: root.strings.t("clock.note")
    color: root.muted
    font.pixelSize: Style.font.caption
  }
}
