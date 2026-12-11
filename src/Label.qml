import QtQuick
import qs.Commons

// Text that never interprets markup, since much of it comes from the network.
Text {
  textFormat: Text.PlainText
  font.family: Style.font.family
  font.pixelSize: Style.font.body
}
