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
        spacing: 12
        MetricCard {
            title: "Processor"; icon: "cpu"; value: page.backend.cpu
            detail: "Total CPU usage"; history: page.cpuHistory
        }
        MetricCard {
            title: "Memory"; icon: "memory"; accent: Theme.violet; value: page.backend.memory
            detail: page.backend.memoryLabel; history: page.memHistory
        }
        MetricCard {
            title: "System drive"; icon: "disk"; accent: Theme.mint; value: page.backend.disk
            detail: page.backend.diskLabel; history: page.diskHistory
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 219
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "Processor activity"
                    color: Theme.ink
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }
                Text { text: "Recent samples"; color: Theme.muted; font.pixelSize: 12 }
            }
            Sparkline {
                Layout.fillWidth: true
                Layout.fillHeight: true
                points: page.cpuHistory
                accent: Theme.cyan
            }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 83
        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 13
            Icon { name: "power"; color: Theme.cyan; width: 22; height: 22 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text { text: "Active power plan"; color: Theme.muted; font.pixelSize: 12 }
                Text {
                    Layout.fillWidth: true
                    text: page.backend.activePlan || "Unavailable"
                    color: Theme.ink
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }
            GlassButton { text: "Manage plans"; onClicked: page.navigate(1) }
        }
    }
}
