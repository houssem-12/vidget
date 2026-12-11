import QtQuick 2.12
import Lomiri.Components 1.3

Rectangle {
    id: root
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: units.gu(6.5)
    implicitHeight: units.gu(3.6)
    radius: height / 2
    color: checked ? Theme.accent : Theme.surface2
    border.width: 1
    border.color: checked ? Theme.accent : Theme.sub
    Behavior on color { ColorAnimation { duration: 140 } }

    Rectangle {
        id: knob
        width: parent.height - units.dp(8)
        height: width
        radius: width / 2
        y: units.dp(4)
        x: root.checked ? parent.width - width - units.dp(4) : units.dp(4)
        color: root.checked ? "#FFFFFF" : Theme.sub
        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -units.dp(6)
        onClicked: { root.checked = !root.checked; root.toggled(root.checked) }
    }
}
