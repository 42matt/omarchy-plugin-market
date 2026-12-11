import QtQuick
import qs.Commons

// A plain on/off switch that looks the same in both states: only the knob moves.
// Omarchy's ToggleSwitch always highlights itself when on.
Item {
  id: root

  property bool checked: false
  property color foreground: "white"
  readonly property alias containsMouse: mouse.containsMouse
  readonly property int inset: 3
  readonly property bool rounded: Style.cornerRadius > 0

  signal toggled()

  implicitHeight: Math.round(Style.font.body * 1.3)
  implicitWidth: Math.round(implicitHeight * 1.9)

  Rectangle {
    anchors.fill: parent
    radius: root.rounded ? height / 2 : 0
    color: "transparent"
    border.width: 1
    border.color: Qt.darker(root.foreground, 1.35)
  }

  Rectangle {
    width: root.height - 2 * root.inset
    height: width
    radius: root.rounded ? height / 2 : 0
    x: root.checked !== root.LayoutMirroring.enabled ? root.width - width - root.inset : root.inset
    y: root.inset
    color: Qt.darker(root.foreground, 1.35)

    Behavior on x { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()
  }
}
