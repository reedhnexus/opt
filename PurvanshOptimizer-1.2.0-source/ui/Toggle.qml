import QtQuick
import QtQuick.Controls.Basic

Switch {
    id: control
    implicitHeight: 28
    implicitWidth: 44
    opacity: enabled ? 1 : 0.48
    padding: 0
    hoverEnabled: true
    indicator: Rectangle {
        implicitWidth: 44
        implicitHeight: 24
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: 12
        color: control.checked ? Theme.alpha(Theme.cyan, 0.9) : Theme.raised
        border.width: control.visualFocus ? 2 : 1
        border.color: control.visualFocus ? Theme.cyan : Theme.strokeHi
        Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
        Rectangle {
            width: 18; height: 18; radius: 9
            y: 3
            x: control.checked ? parent.width - width - 3 : 3
            color: control.checked ? Theme.bg0 : Theme.muted
            Behavior on x { NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Item {}
}
