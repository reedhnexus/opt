import QtQuick
import QtQuick.Layouts

RowLayout {
    id: stats
    required property var hardware
    property bool average: false
    spacing: 10

    function percent(value) {
        return value === undefined || value < 0 ? "—" : value + "%"
    }

    Repeater {
        model: [
            { name: stats.average ? "Avg. CPU" : "CPU", value: stats.percent(stats.average ? stats.hardware.averageCpu : stats.hardware.cpu) },
            { name: stats.average ? "Avg. GPU" : "GPU", value: stats.percent(stats.average ? stats.hardware.averageGpu : stats.hardware.gpu) },
            { name: "Process RAM", value: stats.hardware.memoryMiB === undefined || stats.hardware.memoryMiB < 0
                                         ? "—" : stats.hardware.memoryMiB + " MiB" }
        ]
        ColumnLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: 3
            Text { text: modelData.name; color: Theme.muted; font.pixelSize: 12 }
            Text { text: modelData.value; color: Theme.ink; font.pixelSize: 19; font.weight: Font.DemiBold }
        }
    }
}
