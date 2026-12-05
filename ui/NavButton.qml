import QtQuick
import QtQuick.Controls.Basic

Button {
    id: nav
    property string iconName: ""
    property bool active: false
    property color dot: "transparent"   // optional status dot on the right

    implicitHeight: 46
    leftPadding: 16
    rightPadding: 14
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    font.pixelSize: 14
    font.weight: nav.active ? Font.DemiBold : Font.Medium

    contentItem: Item {
        implicitHeight: 22
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Icon {
                name: nav.iconName
                width: 20; height: 20
                color: nav.active ? Theme.cyan : (nav.hovered ? Theme.ink : Theme.muted)
            }
            Text {
                text: nav.text
                font: nav.font
                color: nav.active ? Theme.ink : (nav.hovered ? Theme.ink : Theme.muted)
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Rectangle {
            visible: nav.dot.a > 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 8; height: 8; radius: 4
            color: nav.dot
        }
    }

    background: Rectangle {
        radius: 13
        color: nav.active ? Theme.alpha(Theme.cyan, 0.11)
               : (nav.hovered ? Qt.rgba(1, 1, 1, 0.05) : "transparent")
        border.width: nav.visualFocus ? 2 : (nav.active ? 1 : 0)
        border.color: nav.visualFocus ? Theme.cyan : Theme.alpha(Theme.cyan, 0.28)
        Behavior on color { ColorAnimation { duration: Theme.ms(140) } }
        Rectangle {
            width: 3
            height: nav.active ? 22 : 0
            radius: 2
            color: Theme.cyan
            anchors.left: parent.left
            anchors.leftMargin: 3
            anchors.verticalCenter: parent.verticalCenter
            Behavior on height { NumberAnimation { duration: Theme.ms(200); easing.type: Easing.OutCubic } }
        }
    }
}
