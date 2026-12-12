import QtQuick
import QtQuick.Layouts

RowLayout {
    spacing: 10
    Rectangle {
        Layout.preferredWidth: 36
        Layout.preferredHeight: 36
        radius: 9
        color: Theme.action
        Text {
            anchors.centerIn: parent
            text: "P"
            color: Theme.actionText
            font.pixelSize: 21
            font.weight: Font.Bold
        }
    }
    ColumnLayout {
        spacing: 0
        Text { text: "Phantom"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
        Text { text: "Optimiser"; color: Theme.muted; font.pixelSize: 12 }
    }
}
