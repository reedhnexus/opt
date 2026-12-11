import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

TextField {
    id: field
    property bool revealable: false
    property bool revealed: false

    Layout.fillWidth: true
    implicitHeight: 50
    leftPadding: 16
    rightPadding: revealable ? 68 : 16
    color: Theme.ink
    placeholderTextColor: Theme.dim
    selectionColor: Theme.action
    selectedTextColor: Theme.actionText
    font.pixelSize: 15
    echoMode: revealable && !revealed ? TextInput.Password : TextInput.Normal

    background: Rectangle {
        radius: 12
        color: field.activeFocus ? Theme.panelTop : Theme.bg1
        border.width: field.activeFocus ? 2 : 1
        border.color: field.activeFocus ? Theme.cyan : (field.hovered ? Theme.strokeHi : Theme.stroke)
        Behavior on border.color { ColorAnimation { duration: Theme.ms(150) } }
    }

    Text {
        visible: field.revealable
        text: field.revealed ? "Hide" : "Show"
        color: Theme.cyan
        font.pixelSize: 13
        font.weight: Font.DemiBold
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            onClicked: field.revealed = !field.revealed
        }
    }
}
