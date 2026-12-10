import QtQuick

Rectangle {
    id: chip
    property string text: ""
    property color tone: Theme.cyan
    property bool dot: true
    property string icon: ""
    property bool interactive: false
    signal clicked()

    implicitHeight: 30
    implicitWidth: row.implicitWidth + 26
    radius: height / 2
    color: Theme.alpha(tone, 0.12)
    border.width: 1
    border.color: Theme.alpha(tone, 0.38)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Rectangle {
            visible: chip.dot && chip.icon.length === 0
            width: 7; height: 7; radius: 3.5
            color: chip.tone
            anchors.verticalCenter: parent.verticalCenter
        }
        Icon {
            visible: chip.icon.length > 0
            name: chip.icon
            width: 14; height: 14
            color: chip.tone
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: chip.text
            color: chip.tone
            font.pixelSize: 12
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: chip.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
