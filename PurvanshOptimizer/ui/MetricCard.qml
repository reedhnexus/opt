import QtQuick
import QtQuick.Layouts

GlassPanel {
    id: card
    required property string title
    required property string detail
    required property string symbol
    required property int value
    property color accent: "#81e0ff"
    property bool motion: true
    implicitHeight: 150
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    edge: hover.hovered ? "#77add4" : "#35496a"
    upper: hover.hovered ? "#2b3f5a" : "#202e46"
    transform: Translate {
        y: card.motion && hover.hovered ? -3 : 0
        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    Behavior on upper { ColorAnimation { duration: card.motion ? 180 : 0 } }
    HoverHandler { id: hover }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 17
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: card.title
                color: "#d1def3"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            Text { text: card.symbol; color: card.accent; font.pixelSize: 17 }
        }
        Text {
            color: "#f1f7ff"
            text: card.value < 0 ? "—" : card.value + "%"
            font.pixelSize: 34
            font.weight: Font.DemiBold
            Accessible.name: card.title + " " + text
        }
        Rectangle {
            Layout.fillWidth: true
            height: 4
            radius: 2
            color: "#364762"
            Rectangle {
                width: parent.width * Math.max(0, card.value) / 100
                height: parent.height
                radius: 2
                color: card.accent
                Behavior on width { NumberAnimation { duration: card.motion ? 380 : 0 } }
            }
        }
        Text {
            Layout.fillWidth: true
            text: card.detail
            color: "#acbdd9"
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }
}
