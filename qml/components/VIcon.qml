import QtQuick 2.12

Canvas {
    id: root
    property string name: "download"
    property color color: Theme.text
    property real size: 24
    width: size
    height: size
    antialiasing: true

    onNameChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()

    onPaint: {
        var c = getContext("2d")
        c.reset()
        var s = width / 24.0
        c.scale(s, s)
        c.strokeStyle = root.color
        c.fillStyle = root.color
        c.lineWidth = 2
        c.lineCap = "round"
        c.lineJoin = "round"
        c.beginPath()
        switch (root.name) {
        case "download":
            c.moveTo(12, 4); c.lineTo(12, 15)
            c.moveTo(7.5, 10.5); c.lineTo(12, 15); c.lineTo(16.5, 10.5)
            c.moveTo(5, 19.5); c.lineTo(19, 19.5)
            c.stroke(); break
        case "list":
            c.moveTo(8, 7); c.lineTo(20, 7)
            c.moveTo(8, 12); c.lineTo(20, 12)
            c.moveTo(8, 17); c.lineTo(20, 17)
            c.stroke()
            c.beginPath(); c.arc(4.2, 7, 1.2, 0, 6.2832); c.fill()
            c.beginPath(); c.arc(4.2, 12, 1.2, 0, 6.2832); c.fill()
            c.beginPath(); c.arc(4.2, 17, 1.2, 0, 6.2832); c.fill()
            break
        case "sliders":
            c.moveTo(4, 7); c.lineTo(20, 7)
            c.moveTo(4, 17); c.lineTo(20, 17)
            c.stroke()
            c.beginPath(); c.arc(9, 7, 2.6, 0, 6.2832); c.fillStyle = Theme.bg; c.fill(); c.stroke()
            c.beginPath(); c.arc(15, 17, 2.6, 0, 6.2832); c.fillStyle = Theme.bg; c.fill(); c.stroke()
            break
        case "video":
            c.moveTo(4, 7.5); c.lineTo(15, 7.5); c.lineTo(15, 16.5); c.lineTo(4, 16.5); c.closePath()
            c.moveTo(15, 11); c.lineTo(20, 8); c.lineTo(20, 16); c.lineTo(15, 13)
            c.stroke(); break
        case "music":
            c.moveTo(9, 17.5); c.lineTo(9, 5.5); c.lineTo(19, 3.5); c.lineTo(19, 15.5)
            c.stroke()
            c.beginPath(); c.arc(6.8, 17.5, 2.2, 0, 6.2832); c.stroke()
            c.beginPath(); c.arc(16.8, 15.5, 2.2, 0, 6.2832); c.stroke()
            break
        case "folder":
            c.moveTo(3.5, 7); c.lineTo(9.5, 7); c.lineTo(11.5, 9); c.lineTo(20.5, 9); c.lineTo(20.5, 18.5); c.lineTo(3.5, 18.5); c.closePath()
            c.stroke(); break
        case "close":
            c.moveTo(6, 6); c.lineTo(18, 18)
            c.moveTo(18, 6); c.lineTo(6, 18)
            c.stroke(); break
        case "check":
            c.moveTo(5, 12.5); c.lineTo(10, 17.5); c.lineTo(19, 7)
            c.stroke(); break
        case "refresh":
            c.arc(12, 12, 7.5, -0.6, 4.4); c.stroke()
            c.beginPath(); c.moveTo(17.5, 3.8); c.lineTo(18.2, 8.2); c.lineTo(13.8, 8.0); c.stroke()
            break
        case "play":
            c.moveTo(8, 5.5); c.lineTo(18.5, 12); c.lineTo(8, 18.5); c.closePath(); c.fill(); break
        default:
            c.arc(12, 12, 6, 0, 6.2832); c.stroke()
        }
    }
}
