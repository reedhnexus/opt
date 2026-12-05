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
    scale: motion && down ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    contentItem: Item {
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
                color: control.primary ? "#04111f" : (control.locked ? Theme.amber : Theme.ink)
                font: control.font
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    background: Item {
        Glow {
            visible: control.primary && control.enabled
            anchors.centerIn: parent
            width: parent.width + 70
            height: parent.height + 70
            color: Theme.cyan
            strength: control.hovered ? 0.34 : 0.2
            Behavior on strength { NumberAnimation { duration: Theme.ms(180) } }
        }
        GlassPanel {
            anchors.fill: parent
            radius: 13
            sheen: !control.quiet
            upper: control.primary ? (control.hovered ? "#c4fbff" : "#9cf3ff")
                   : control.quiet ? Qt.rgba(1, 1, 1, control.hovered ? 0.08 : 0)
                   : (control.hovered ? "#2e4468" : "#233350")
            lower: control.primary ? (control.hovered ? "#6cd0ff" : "#4eaaf7")
                   : control.quiet ? Qt.rgba(1, 1, 1, control.hovered ? 0.05 : 0)
                   : (control.hovered ? "#1f3354" : "#16233b")
            edge: control.visualFocus ? "#d9fdff"
                  : control.primary ? "#a9f5ff"
                  : control.locked ? Theme.alpha(Theme.amber, 0.55)
                  : control.hovered ? Theme.strokeHi
                  : (control.quiet ? Theme.stroke : "#2f4468")
            border.width: control.visualFocus ? 2 : 1
            Behavior on upper { ColorAnimation { duration: Theme.ms(150) } }
            Behavior on lower { ColorAnimation { duration: Theme.ms(150) } }
        }
    }
}
