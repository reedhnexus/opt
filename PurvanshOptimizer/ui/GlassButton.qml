import QtQuick
import QtQuick.Controls.Basic

Button {
    id: control
    property bool primary: false
    property bool motion: true
    implicitHeight: 44
    implicitWidth: 136
    leftPadding: 17
    rightPadding: 17
    hoverEnabled: true
    font.pixelSize: 14
    font.weight: Font.DemiBold
    opacity: enabled ? 1 : 0.45
    scale: motion && down ? 0.975 : (motion && hovered ? 1.025 : 1)
    z: hovered ? 1 : 0
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    contentItem: Text {
        text: control.text
        color: control.primary ? "#061424" : "#e3efff"
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: GlassPanel {
        radius: 12
        upper: control.primary ? (control.hovered ? "#d0ffff" : "#a7f8ff")
                               : (control.hovered ? "#354e72" : "#25354f")
        lower: control.primary ? (control.hovered ? "#72d6ff" : "#62b9fa")
                               : (control.hovered ? "#233959" : "#17253e")
        edge: control.visualFocus ? "#d5fcff"
              : (control.primary ? "#8ce7ff" : (control.hovered ? "#77acd7" : "#3d5476"))
        border.width: control.visualFocus ? 2 : 1
        Behavior on upper { ColorAnimation { duration: control.motion ? 160 : 0 } }
        Behavior on lower { ColorAnimation { duration: control.motion ? 160 : 0 } }
    }
}
