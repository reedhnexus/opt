import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property bool dark
    required property bool motion
    signal themeRequested(bool dark)
    signal motionRequested(bool enabled)
    spacing: 12

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 90
        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                Text { text: "Appearance"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: "Choose a theme for the app."; color: Theme.muted }
            }
            GlassButton {
                text: "Light"
                primary: !page.dark
                Accessible.name: "Light appearance"
                onClicked: page.themeRequested(false)
            }
            GlassButton {
                text: "Dark"
                primary: page.dark
                Accessible.name: "Dark appearance"
                onClicked: page.themeRequested(true)
            }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 82
        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                Text { text: "Animations"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: "Animate switches and navigation."; color: Theme.muted }
            }
            Toggle {
                checked: page.motion
                Accessible.name: "Animations"
                onToggled: page.motionRequested(checked)
            }
        }
    }
}
