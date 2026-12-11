import QtQuick
import QtQuick.Controls.Basic

Button {
    id: control
    property bool primary: false
    property bool quiet: false
    property bool locked: false   // shows a lock glyph; the click should lead to activation
    property string iconName: ""
    property bool motion: Theme.motion

    implicitHeight: 44
    implicitWidth: Math.max(112, implicitContentWidth + leftPadding + rightPadding)
    leftPadding: 18
    rightPadding: 18
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    font.pixelSize: 14
    font.weight: Font.DemiBold
    opacity: enabled ? 1 : 0.4
    // Animate the visuals while keeping the full hit area in place.
    property real pressScale: motion && down ? 0.97 : 1
    Behavior on pressScale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    contentItem: Item {
        scale: control.pressScale
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Icon {
                visible: control.locked || control.iconName.length > 0
                name: control.locked ? "lock" : control.iconName
                color: label.color
                width: 16
                height: 16
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                id: label
                text: control.text
                visible: text.length > 0
                color: control.primary ? Theme.actionText : (control.locked ? Theme.amber : Theme.ink)
                font: control.font
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    background: Rectangle {
        scale: control.pressScale
        radius: 8
        color: control.primary ? (control.hovered ? Theme.actionHover : Theme.action)
             : (control.hovered ? Theme.raised : (control.quiet ? "transparent" : Theme.panelTop))
        border.width: control.visualFocus ? 2 : 1
        border.color: control.visualFocus ? Theme.cyan
                    : control.primary ? color
                    : control.locked ? Theme.alpha(Theme.amber, 0.55) : Theme.stroke
    }
}
