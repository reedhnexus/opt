import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    property var cpuHistory: []
    property var memHistory: []
    property var diskHistory: []
    signal navigate(int target)
    spacing: 15

    RowLayout {
        Layout.fillWidth: true
        spacing: 14

        GlassPanel {
            Layout.fillWidth: true
            Layout.preferredWidth: 575
            Layout.preferredHeight: 254
            upper: Theme.bg1
            PerformanceGraphic {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: 3
                width: Math.min(parent.width * 0.48, 280)
                height: 225
            }
            ColumnLayout {
                anchors.left: parent.left
                anchors.leftMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * 0.54 - 22
                spacing: 9
                Text { text: "Game performance"; color: Theme.cyan; font.pixelSize: 13; font.weight: Font.DemiBold }
                Text {
                    Layout.fillWidth: true
                    text: "Set up your next session"
                    color: Theme.ink
                    wrapMode: Text.WordWrap
                    font.pixelSize: 28
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    text: "Apply Balanced optimizations and track your game’s hardware usage live."
                    color: Theme.muted
                    wrapMode: Text.WordWrap
                    font.pixelSize: 13
                }
                GlassButton {
                    Layout.topMargin: 7
                    text: "Open Game Mode"
                    iconName: "game"
                    primary: true
                    onClicked: page.navigate(6)
                }
            }
        }

        GlassPanel {
            Layout.fillWidth: true
            Layout.preferredWidth: 355
            Layout.minimumWidth: 270
            Layout.preferredHeight: 254
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 17
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "Hardware monitor"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Chip {
                        text: page.backend.hardware.running ? "Live" : "Open"
                        tone: page.backend.hardware.running ? Theme.mint : Theme.cyan
                        interactive: true
                        onClicked: page.navigate(7)
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: page.backend.hardware.name || "No game selected"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.ink
                    font.pixelSize: 21
                    font.weight: Font.DemiBold
                }
                Text {
                    text: page.backend.hardware.running ? "Tracking a running process"
                          : page.backend.hardware.name ? "Last session" : "Select a running game to start"
                    color: Theme.muted
                    font.pixelSize: 12
                }
                SessionStats { Layout.fillWidth: true; hardware: page.backend.hardware; average: true }
                Item { Layout.fillHeight: true }
                GlassButton {
                    Layout.fillWidth: true
                    quiet: true
                    text: page.backend.hardware.name ? "View session" : "Choose game"
                    onClicked: page.navigate(7)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        GlassPanel {
            Layout.fillWidth: true
            Layout.preferredWidth: 575
            Layout.preferredHeight: 172
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                Text { text: "Processor activity"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                Sparkline { Layout.fillWidth: true; Layout.fillHeight: true; points: page.cpuHistory }
            }
        }
        GlassPanel {
            Layout.fillWidth: true
            Layout.preferredWidth: 355
            Layout.minimumWidth: 270
            Layout.preferredHeight: 172
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                Text { text: "System usage"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                UsageBar { Layout.fillWidth: true; label: "CPU"; value: page.backend.cpu }
                UsageBar { Layout.fillWidth: true; label: "RAM"; value: page.backend.memory; fill: Theme.violet }
                UsageBar { Layout.fillWidth: true; label: "GPU"; value: page.backend.hardware.systemGpu ?? -1; fill: Theme.mint }
                UsageBar { Layout.fillWidth: true; label: "Disk"; value: page.backend.disk; fill: Theme.blue }
            }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 70
        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            Text {
                Layout.fillWidth: true
                text: "Power plan  ·  " + (page.backend.activePlan || "Unavailable")
                color: Theme.ink
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            GlassButton { text: "Power plans"; onClicked: page.navigate(1) }
            GlassButton { text: "Windows tweaks"; onClicked: page.navigate(2) }
        }
    }
}
