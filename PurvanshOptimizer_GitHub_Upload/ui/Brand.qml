import QtQuick
import QtQuick.Layouts

RowLayout {
    spacing: 12

    Rectangle {
        Layout.preferredWidth: 42
        Layout.preferredHeight: 42
        radius: 13
        border.width: 1
        border.color: Theme.alpha(Theme.cyan, 0.55)
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: "#2d5a86" }
            GradientStop { position: 1; color: "#16304f" }
        }
        Text {
            anchors.centerIn: parent
            text: "P"
            color: "#b4f3ff"
            font.pixelSize: 24
            font.weight: Font.Bold
        }
    }
    ColumnLayout {
        spacing: 0
        Text {
            text: "PURVANSH"
            color: Theme.ink
            font.pixelSize: 13
            font.weight: Font.Bold
            font.letterSpacing: 2.6
        }
        Text {
            text: "OPTIMIZER"
            color: Theme.cyan
            font.pixelSize: 10
            font.weight: Font.DemiBold
            font.letterSpacing: 3.4
        }
    }
}
