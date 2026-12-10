import QtQuick

Rectangle {
    id: toast
    property string message: ""
    property bool shown: false

    function show(text) {
        if (!text || text.length === 0)
            return
        message = text
        shown = true
        hideTimer.restart()
    }

    implicitHeight: 48
    implicitWidth: Math.min(460, row.implicitWidth + 36)
    radius: 15
    color: Theme.panelTop
    border.width: 1
    border.color: Theme.alpha(Theme.cyan, 0.4)
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
    transform: Translate {
        y: toast.shown ? 0 : 12
        Behavior on y { NumberAnimation { duration: Theme.ms(240); easing.type: Easing.OutCubic } }
    }

    Timer { id: hideTimer; interval: 4300; onTriggered: toast.shown = false }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 11
        Rectangle { width: 8; height: 8; radius: 4; color: Theme.cyan; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: toast.message
            color: Theme.ink
            font.pixelSize: 14
            width: Math.min(implicitWidth, 400)
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Accessible.role: Accessible.AlertMessage
    Accessible.name: toast.message
}
