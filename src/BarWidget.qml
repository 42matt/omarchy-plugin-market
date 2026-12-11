import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "MarketData.js" as MarketData

BarWidget {
  id: root
  moduleName: "42matt.market"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  property bool popupOpen: false
  property int selectedTab: 0
  property var currencyQuotes: []
  property var etfQuotes: []
  property var pendingEtfQuotes: []
  property bool currencyLoading: false
  property bool etfLoading: false
  property string currencyError: ""
  property string etfError: ""
  property int currencyProviderIndex: 0
  property var failedEtfProviders: []
  property int etfIndex: 0
  property int etfProviderIndex: 0
  property string activeEtfSymbol: ""
  property string activeEtfProvider: ""
  property string activeEtfUrl: ""
  readonly property color contentForeground: root.bar ? root.bar.foreground : Commons.Color.popups.text

  function close() { popupOpen = false }

  function openPanel() {
    popupOpen = true
    refresh()
  }

  function refresh() {
    fetchCurrencies()
    startEtfRefresh()
  }

  function fetchCurrencies() {
    if (currencyLoading) return
    currencyLoading = true
    currencyProviderIndex = 0
    currencyError = ""
    launchCurrencyProvider()
  }

  function launchCurrencyProvider() {
    if (currencyProviderIndex >= MarketData.CURRENCY_PROVIDERS.length) {
      currencyLoading = false
      currencyError = strings.t("errors.currencyFetch")
      return
    }
    var provider = MarketData.CURRENCY_PROVIDERS[currencyProviderIndex]
    var url = MarketData.currencyUrl(provider)
    if (!MarketData.isAllowedCurrencyUrl(url, provider)) {
      currencyProviderIndex++
      launchCurrencyProvider()
      return
    }
    currencyProcess.command = [
      "curl", "-fsS", "--max-time", "5", "--max-filesize", String(MarketData.MAX_RESPONSE_CHARS),
      "--proto", "=https", "--max-redirs", "0",
      "-H", "User-Agent: 42matt.market/0.1.0 (Omarchy shell plugin)",
      "-H", "Accept: application/json, text/plain, */*", url
    ]
    currencyProcess.running = true
  }

  function finishCurrencyRequest(raw) {
    var provider = MarketData.CURRENCY_PROVIDERS[currencyProviderIndex]
    var url = MarketData.currencyUrl(provider)
    if (!MarketData.isAllowedCurrencyUrl(url, provider)) {
      currencyProviderIndex++
      launchCurrencyProvider()
      return
    }
    var parsed = MarketData.parseCurrencyResponse(raw, provider)
    if (parsed) {
      currencyQuotes = parsed
      currencyError = ""
      currencyLoading = false
      return
    }
    currencyProviderIndex++
    if (currencyProviderIndex < MarketData.CURRENCY_PROVIDERS.length)
      launchCurrencyProvider()
    else {
      currencyLoading = false
      currencyError = strings.t("errors.badCurrencyResponse")
    }
  }

  function startEtfRefresh() {
    pendingEtfQuotes = []
    failedEtfProviders = []
    etfError = ""
    etfIndex = 0
    etfProviderIndex = 0
    etfLoading = true
    fetchNextEtf()
  }

  function fetchNextEtf() {
    if (etfIndex >= MarketData.ETF_SYMBOLS.length) {
      etfQuotes = mergeEtfQuotes(pendingEtfQuotes, etfQuotes)
      etfLoading = false
      return
    }
    activeEtfSymbol = MarketData.ETF_SYMBOLS[etfIndex]
    while (etfProviderIndex < MarketData.ETF_PROVIDERS.length &&
           failedEtfProviders.indexOf(MarketData.ETF_PROVIDERS[etfProviderIndex]) !== -1)
      etfProviderIndex++
    if (etfProviderIndex >= MarketData.ETF_PROVIDERS.length) {
      etfError = strings.t("errors.noEtfData").arg(activeEtfSymbol)
      pendingEtfQuotes = pendingEtfQuotes.concat([{ symbol: activeEtfSymbol, error: true }])
      etfIndex++
      etfProviderIndex = 0
      fetchNextEtf()
      return
    }
    activeEtfProvider = MarketData.ETF_PROVIDERS[etfProviderIndex]
    activeEtfUrl = MarketData.requestUrl(activeEtfProvider, activeEtfSymbol)
    if (!MarketData.isAllowedRequestUrl(activeEtfUrl, activeEtfProvider, activeEtfSymbol)) {
      etfError = strings.t("errors.blockedUrl")
      etfIndex++
      etfProviderIndex = 0
      fetchNextEtf()
      return
    }
    etfProcess.command = [
      "curl", "-fsS", "--max-time", "5", "--max-filesize", String(MarketData.MAX_RESPONSE_CHARS),
      "--proto", "=https", "--max-redirs", "0",
      "-H", "User-Agent: 42matt.market/0.1.0 (Omarchy shell plugin)",
      "-H", "Accept: application/json, text/plain, */*", activeEtfUrl
    ]
    etfProcess.running = true
  }

  function finishEtfRequest(raw) {
    if (activeEtfUrl !== MarketData.requestUrl(activeEtfProvider, activeEtfSymbol) ||
        !MarketData.isAllowedRequestUrl(activeEtfUrl, activeEtfProvider, activeEtfSymbol)) {
      etfError = strings.t("errors.blockedUrl")
      etfProviderIndex = MarketData.ETF_PROVIDERS.length
      fetchNextEtf()
      return
    }
    var quote = activeEtfProvider === "nasdaq"
      ? MarketData.parseNasdaqResponse(raw, activeEtfSymbol)
      : activeEtfProvider === "stooq"
        ? MarketData.parseStooqResponse(raw, activeEtfSymbol)
        : MarketData.parseYahooResponse(raw, activeEtfSymbol)
    if (quote) {
      pendingEtfQuotes = pendingEtfQuotes.concat([quote])
      etfIndex++
      etfProviderIndex = 0
    } else {
      if (failedEtfProviders.indexOf(activeEtfProvider) === -1)
        failedEtfProviders = failedEtfProviders.concat([activeEtfProvider])
      etfProviderIndex++
    }
    fetchNextEtf()
  }

  function mergeEtfQuotes(updated, previous) {
    var result = []
    for (var i = 0; i < MarketData.ETF_SYMBOLS.length; i++) {
      var symbol = MarketData.ETF_SYMBOLS[i]
      var quote = null
      for (var j = 0; j < updated.length; j++)
        if (updated[j].symbol === symbol && !updated[j].error) quote = updated[j]
      if (!quote) {
        for (var k = 0; k < previous.length; k++) {
          if (previous[k].symbol === symbol && !previous[k].error) {
            quote = {
              symbol: previous[k].symbol,
              price: previous[k].price,
              date: previous[k].date,
              changePct: previous[k].changePct,
              source: previous[k].source,
              lastKnown: true
            }
          }
        }
      }
      result.push(quote || { symbol: symbol, error: true })
    }
    return result
  }

  function formatted(value, decimals) {
    return Commons.I18n.formatNumber(value, decimals)
  }

  function ageLabel(date) {
    var age = MarketData.ageInCalendarDays(date, new Date())
    if (age < 0) return strings.t("data.dateUnavailable")
    return strings.t("data.asOf").arg(date).arg(age === 0
      ? strings.t("data.today")
      : age === 1 ? strings.t("data.oneDayAgo") : strings.t("data.daysAgo").arg(age))
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰄪"
    tooltipText: strings.t("panel.title")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) {
        if (root.popupOpen) root.close()
        else root.openPanel()
      }
    }
  }

  Process {
    id: currencyProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.finishCurrencyRequest(String(text || ""))
    }
  }

  Process {
    id: etfProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.finishEtfRequest(String(text || ""))
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(contentColumn.implicitHeight)

    Column {
      id: contentColumn
      width: parent.width
      spacing: Style.space(10)

      Row {
        width: parent.width
        spacing: Style.space(10)

        Text {
          textFormat: Text.PlainText
          text: strings.t("panel.title")
          color: root.contentForeground
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
        }

        Item { width: 1; height: 1 }

        Text {
          textFormat: Text.PlainText
          text: root.currencyLoading || root.etfLoading ? strings.t("panel.updating") : strings.t("panel.refresh")
          color: root.contentForeground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          anchors.verticalCenter: parent.verticalCenter
          MouseArea {
            anchors.fill: parent
            enabled: !root.currencyLoading && !root.etfLoading
            onClicked: root.refresh()
          }
        }
      }

      Row {
        spacing: Style.space(14)

        Repeater {
          model: [strings.t("tabs.etf"), strings.t("tabs.currencies")]
          delegate: Text {
            required property int index
            required property string modelData
            textFormat: Text.PlainText
            text: modelData
            color: root.selectedTab === index ? Commons.Color.accent : Qt.darker(root.contentForeground, 1.35)
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: root.selectedTab === index
            MouseArea {
              anchors.fill: parent
              onClicked: root.selectedTab = index
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Qt.darker(root.contentForeground, 2.0)
      }

      Column {
        width: parent.width
        spacing: Style.space(7)
        visible: root.selectedTab === 0

        Repeater {
          model: root.etfQuotes
          delegate: Row {
            required property var modelData
            width: parent.width
            spacing: Style.space(8)

            Text {
              textFormat: Text.PlainText
              text: modelData.symbol
              color: root.contentForeground
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              width: Style.space(48)
            }
            Text {
              textFormat: Text.PlainText
              text: modelData.error ? "Unavailable" : formatted(modelData.price, 2)
              color: modelData.error ? Commons.Color.urgent : root.contentForeground
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }
            Text {
              textFormat: Text.PlainText
              text: modelData.error ? "" : ageLabel(modelData.date) +
                    (modelData.lastKnown ? " · " + strings.t("data.lastKnown") : "") +
                (modelData.changePct === null || modelData.changePct === undefined
                  ? "" : " · " + (modelData.changePct >= 0 ? "+" : "") + formatted(modelData.changePct, 2) + "%") +
                " · " + modelData.source
              color: modelData.error ? Commons.Color.urgent :
                (MarketData.quoteStatus(modelData.date, new Date()).stale ? Commons.Color.urgent : Qt.darker(root.contentForeground, 1.35))
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              anchors.verticalCenter: parent.verticalCenter
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          visible: root.etfLoading && root.etfQuotes.length === 0
          text: strings.t("data.loadingEtf")
          color: Qt.darker(root.contentForeground, 1.35)
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
        Text {
          textFormat: Text.PlainText
          visible: root.etfError !== ""
          text: root.etfError
          color: Commons.Color.urgent
          wrapMode: Text.Wrap
          width: parent.width
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
        Text {
          textFormat: Text.PlainText
          visible: root.etfQuotes.length > 0 && !root.etfLoading
          text: strings.t("data.etfNote")
          color: Qt.darker(root.contentForeground, 1.35)
          wrapMode: Text.Wrap
          width: parent.width
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(7)
        visible: root.selectedTab === 1

        Repeater {
          model: root.currencyQuotes
          delegate: Row {
            required property var modelData
            width: parent.width
            spacing: Style.space(8)

            Text {
              textFormat: Text.PlainText
              text: "1 PLN → " + modelData.code
              color: root.contentForeground
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              width: Style.space(130)
            }
            Text {
              textFormat: Text.PlainText
              text: formatted(modelData.value, 4)
              color: root.contentForeground
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }
            Text {
              textFormat: Text.PlainText
              text: ageLabel(modelData.date) + " · " + modelData.source
              color: MarketData.quoteStatus(modelData.date, new Date()).stale
                ? Commons.Color.urgent : Qt.darker(root.contentForeground, 1.35)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              anchors.verticalCenter: parent.verticalCenter
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          visible: root.currencyQuotes.length === 0 && root.currencyLoading
          text: strings.t("data.loadingRates")
          color: Qt.darker(root.contentForeground, 1.35)
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
        Text {
          textFormat: Text.PlainText
          visible: root.currencyError !== ""
          text: root.currencyError
          color: Commons.Color.urgent
          wrapMode: Text.Wrap
          width: parent.width
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
        Text {
          textFormat: Text.PlainText
          visible: root.currencyQuotes.length > 0
          text: root.currencyQuotes.length > 0
            ? strings.t("data.rateAsOf").arg(root.currencyQuotes[0].date).arg(root.currencyQuotes[0].source)
            : ""
          color: Qt.darker(root.contentForeground, 1.35)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
