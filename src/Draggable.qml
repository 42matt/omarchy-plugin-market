import QtQuick
import qs.Commons

// One row of a ReorderColumn. Its content follows the pointer while dragged.
Item {
  id: root

  required property var list
  required property int position
  default property alias content: holder.data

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
    opacity: root.dragged ? 0.8 : 1

    Behavior on y {
      enabled: root.list.dragFrom >= 0 && !root.dragged
      NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
    }
  }

  // The area stays put while the content moves, so pointer positions stay comparable.
  MouseArea {
    property real startY: 0

    anchors.fill: parent
    // Otherwise the scrolling list would take over the vertical drag.
    preventStealing: true
    cursorShape: root.dragged ? Qt.ClosedHandCursor : Qt.OpenHandCursor

    onPressed: function (mouse) { startY = mouse.y }
    onPositionChanged: function (mouse) {
      var distance = mouse.y - startY
      // A small wobble during a click is not a drag.
      if (!root.dragged && Math.abs(distance) < Style.space(6)) return
      var step = root.height + root.list.spacing
      root.offset = distance
      root.list.dragStep = step
      root.list.dragTo = Math.max(0, Math.min(root.list.count - 1, root.position + Math.round(distance / step)))
      root.list.dragFrom = root.position
    }
    onReleased: finish(true)
    onCanceled: finish(false)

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
