import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    spacing: 14

    Component.onCompleted: backend.refreshGameWindows()

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 133
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 9
            Text {
                Layout.fillWidth: true
                text: page.backend.windows ? "Launch a supported game, then select it"
                                           : "Process and GPU telemetry require Windows"
                color: Theme.ink
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
            RowLayout {
                Layout.fillWidth: true
                ComboBox {
                    id: games
                    Layout.fillWidth: true
                    enabled: page.backend.windows
                    model: page.backend.gameWindows
                    textRole: "name"
                    valueRole: "pid"
                    displayText: currentIndex < 0 ? "No supported game running" : currentText
                    Accessible.name: "Running game window"
                }
                GlassButton {
                    text: "Refresh"
                    enabled: page.backend.windows
                    onClicked: page.backend.refreshGameWindows()
                }
                GlassButton {
                    primary: true
                    text: "Start tracking"
                    enabled: page.backend.windows && games.currentIndex >= 0
                    onClicked: page.backend.startGameMonitor(games.currentValue)
                }
            }
            Text {
                Layout.fillWidth: true
                text: page.backend.hardware.error || "Supported games include VALORANT, Roblox, Fortnite and Counter-Strike 2."
                textFormat: Text.PlainText
                color: page.backend.hardware.error ? Theme.rose : Theme.muted
                wrapMode: Text.WordWrap
                font.pixelSize: 12
            }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 228
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: page.backend.hardware.name || "Waiting for a game"
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: Theme.ink
                    font.pixelSize: 21
                    font.weight: Font.DemiBold
                }
                Chip {
                    text: page.backend.hardware.running ? "Live"
                          : page.backend.hardware.name ? "Ended" : "Idle"
                    tone: page.backend.hardware.running ? Theme.mint : Theme.muted
                }
                GlassButton {
                    visible: page.backend.hardware.running === true
                    text: "Stop tracking"
                    onClicked: page.backend.stopGameMonitor()
                }
            }
            Text {
                readonly property int elapsed: page.backend.hardware.seconds ?? 0
                text: Math.floor(elapsed / 60) + "m " + (elapsed % 60) + "s tracked"
                color: Theme.muted
            }
            SessionStats { Layout.fillWidth: true; hardware: page.backend.hardware }
            Text {
                Layout.fillWidth: true
                text: "Session averages · CPU " + (page.backend.hardware.averageCpu >= 0 ? page.backend.hardware.averageCpu + "%" : "—")
                      + "  ·  GPU " + (page.backend.hardware.averageGpu >= 0 ? page.backend.hardware.averageGpu + "%" : "—")
                      + (page.backend.hardware.fpsStatus ? "\n" + page.backend.hardware.fpsStatus : "")
                color: Theme.muted
            }
            Item { Layout.fillHeight: true }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 170
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            Text { text: "System usage"; color: Theme.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
            UsageBar { Layout.fillWidth: true; label: "CPU"; value: page.backend.cpu }
            UsageBar { Layout.fillWidth: true; label: "RAM"; value: page.backend.memory; fill: Theme.violet }
            UsageBar { Layout.fillWidth: true; label: "GPU"; value: page.backend.hardware.systemGpu ?? -1; fill: Theme.mint }
        }
    }
}
