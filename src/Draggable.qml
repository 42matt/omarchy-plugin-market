import QtQuick
import qs.Commons

// One row of a ReorderColumn. A click emits `clicked`. Pressing and holding lifts the
// row, and it then follows the pointer until released, to be dropped in a new place.
Item {
  id: root

  required property var list
  required property int position
  default property alias content: holder.data

  signal clicked()

  property real offset: 0
  readonly property bool dragged: list.dragFrom === position
  // How far to step aside for the row being dragged past this one.
  readonly property real shift: {
    var from = list.dragFrom
    var to = list.dragTo
    if (from < 0 || dragged) return 0
    if (position > from && position <= to) return -list.dragStep
    if (position < from && position >= to) return list.dragStep
    return 0
  }

  height: holder.childrenRect.height
  z: dragged ? 1 : 0

  Item {
    id: holder
    width: root.width
    height: childrenRect.height
    y: root.dragged ? root.offset : root.shift
    // Lifted while held.
    opacity: root.dragged ? 0.85 : 1
    scale: root.dragged ? 1.02 : 1

    Behavior on y {
      enabled: root.list.dragFrom >= 0 && !root.dragged
      NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
    }
    Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  }

  // The area stays put while the content moves, so pointer positions stay comparable.
  MouseArea {
    id: area
    property real startY: 0
    property bool holding: false

    anchors.fill: parent
    pressAndHoldInterval: 350
    // Once held, the scrolling list must not take over the vertical drag.
    preventStealing: holding
    cursorShape: root.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor

    onPressed: function (mouse) {
      startY = mouse.y
      holding = false
    }
    onPressAndHold: {
      holding = true
      root.offset = 0
      root.list.dragStep = root.height + root.list.spacing
      root.list.dragTo = root.position
      root.list.dragFrom = root.position
    }
    onPositionChanged: function (mouse) {
      if (!holding) return
      var distance = mouse.y - startY
      root.offset = distance
      root.list.dragTo = Math.max(0, Math.min(root.list.count - 1,
        root.position + Math.round(distance / root.list.dragStep)))
    }
    onClicked: if (!holding) root.clicked()
    onReleased: finish(true)
    onCanceled: finish(false)

    // `holding` stays set until the next press, so the release after a hold is not a click.
    function finish(drop) {
      if (!root.dragged) return
      var list = root.list
      var from = list.dragFrom
      var to = list.dragTo
      list.dragFrom = -1
      list.dragTo = -1
      root.offset = 0
      // Last, because reordering rebuilds the rows, this one included.
      if (drop && from !== to) list.moved(from, to)
    }
  }
}
