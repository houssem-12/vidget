import QtQuick 2.12
import Lomiri.Components 1.3

Rectangle {
    id: root
    property alias text: lbl.text
    property string iconName: ""
    property bool selected: false
    signal clicked()

    readonly property color fg: selected ? "#FFFFFF" : Theme.text

    implicitHeight: units.dp(40)
    implicitWidth: content.implicitWidth + units.dp(28)
    radius: height / 2
    color: selected ? Theme.accent : Theme.surface2
    border.width: 1
    border.color: selected ? Qt.lighter(Theme.accent, 1.2) : Theme.line
    opacity: enabled ? 1 : 0.45
    Behavior on color { ColorAnimation { duration: 120 } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: units.dp(7)
        VIcon {
            visible: root.iconName !== ""
            name: root.iconName
            size: units.dp(18)
            color: root.fg
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: lbl
            color: root.fg
            font.pixelSize: units.dp(14)
            font.weight: root.selected ? Font.DemiBold : Font.Normal
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea { anchors.fill: parent; onClicked: root.clicked() }
}
