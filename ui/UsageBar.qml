import QtQuick
import QtQuick.Layouts

RowLayout {
    id: meter
    required property string label
    required property int value
    property color fill: Theme.cyan
    spacing: 12

    Text { Layout.preferredWidth: 44; text: meter.label; color: Theme.muted; font.pixelSize: 13 }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 7
        radius: 4
        color: Theme.raised
        Rectangle {
            width: parent.width * Math.max(0, Math.min(100, meter.value)) / 100
            height: parent.height
            radius: 4
            color: meter.fill
            Behavior on width { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
        }
    }
    Text {
        Layout.preferredWidth: 39
        horizontalAlignment: Text.AlignRight
        text: meter.value < 0 ? "N/A" : meter.value + "%"
        color: Theme.ink
        font.pixelSize: 13
    }
}
