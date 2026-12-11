import QtQuick
import qs.Commons

// A column of Draggable rows that can be reordered by dragging them up or down.
Column {
  id: root

  // Set while a row is being dragged, so the other rows can make room.
  property int dragFrom: -1
  property int dragTo: -1
  property real dragStep: 0
  property int count: 0

  signal moved(int from, int to)

  spacing: Style.space(7)
}
