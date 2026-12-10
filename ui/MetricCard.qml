import QtQuick
import QtQuick.Layouts

GlassPanel {
    id: card
    required property string title
    required property string detail
    required property string icon
    required property int value
    property var history: []
    property color accent: Theme.cyan

    implicitHeight: 146
    Layout.fillWidth: true
    Layout.preferredWidth: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6
        RowLayout {
            spacing: 7
            Icon { name: card.icon; color: card.accent; width: 17; height: 17 }
            Text { text: card.title; color: Theme.muted; font.weight: Font.DemiBold }
        }
        Text {
            text: card.value < 0 ? "—" : card.value + "%"
            color: Theme.ink
            font.pixelSize: 30
            font.weight: Font.DemiBold
            Accessible.name: card.title + " " + text
        }
        Text {
            Layout.fillWidth: true
            text: card.detail
            color: Theme.dim
            font.pixelSize: 12
            elide: Text.ElideRight
        }
        Sparkline {
            Layout.fillWidth: true
            Layout.fillHeight: true
            points: card.history
            accent: card.accent
        }
    }
}
