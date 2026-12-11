import QtQuick

// Clickable text, underlined on hover.
Label {
  id: root

  property bool active: true
  // Underlines the text while a neighbour that does the same thing is hovered.
  property bool highlighted: false
  readonly property alias hovered: mouse.containsMouse

  signal clicked()

  font.underline: active && (hovered || highlighted)

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.active
    hoverEnabled: true
    cursorShape: root.active ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
  }
}
