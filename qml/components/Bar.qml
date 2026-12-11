import QtQuick 2.12
import Lomiri.Components 1.3

Rectangle {
    id: root
    property real value: 0          // 0..100, negative = indeterminate
    property color tint: Theme.accent
    height: units.dp(6)
    radius: height / 2
    color: Theme.surface2
    clip: true

    Rectangle {
        id: fill
        visible: root.value >= 0
        height: parent.height
        radius: height / 2
        width: parent.width * Math.max(0, Math.min(100, root.value)) / 100
        color: root.tint
        Behavior on width { NumberAnimation { duration: 180 } }
    }
    Rectangle {
        id: ind
        visible: root.value < 0
        width: parent.width * 0.3
        height: parent.height
        radius: height / 2
        color: root.tint
        SequentialAnimation on x {
            running: ind.visible
            loops: Animation.Infinite
            NumberAnimation { from: -ind.width; to: root.width; duration: 1100; easing.type: Easing.InOutQuad }
        }
    }
}
