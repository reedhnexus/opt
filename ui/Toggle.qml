import QtQuick
import QtQuick.Controls.Basic

Switch {
    id: control
    implicitHeight: 28
    padding: 0
    hoverEnabled: true
    indicator: Rectangle {
        implicitWidth: 44
        implicitHeight: 24
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: 12
        color: control.checked ? Theme.alpha(Theme.cyan, 0.9) : "#2a3a58"
        border.width: control.visualFocus ? 2 : 0
        border.color: "white"
        Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
        Rectangle {
            width: 18; height: 18; radius: 9
            y: 3
            x: control.checked ? parent.width - width - 3 : 3
            color: control.checked ? "#04111f" : "#c6d4ec"
            Behavior on x { NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Item {}
}
