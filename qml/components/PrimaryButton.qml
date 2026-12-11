import QtQuick 2.12
import Lomiri.Components 1.3

Rectangle {
    id: root
    property alias text: lbl.text
    property bool flat: false
    property bool busy: false
    property color tint: Theme.accent
    signal clicked()

    implicitHeight: units.dp(48)
    implicitWidth: lbl.implicitWidth + units.dp(40)
    radius: units.dp(14)
    opacity: enabled ? 1 : 0.4
    color: flat ? Theme.surface2 : root.tint
    border.width: 1
    border.color: flat ? Theme.line : Qt.lighter(root.tint, 1.2)

    Text {
        id: lbl
        anchors.centerIn: parent
        color: root.flat ? Theme.text : "#FFFFFF"
        font.pixelSize: units.dp(15)
        font.weight: Font.DemiBold
        visible: !root.busy
    }
    Bar {
        visible: root.busy
        anchors.centerIn: parent
        width: parent.width * 0.5
        tint: root.flat ? Theme.accent : "#FFFFFF"
        color: "#40000000"
        value: -1
    }
    MouseArea {
        anchors.fill: parent
        enabled: !root.busy
        onPressed: root.scale = 0.97
        onReleased: root.scale = 1
        onCanceled: root.scale = 1
        onClicked: root.clicked()
    }
    Behavior on scale { NumberAnimation { duration: 80 } }
}
