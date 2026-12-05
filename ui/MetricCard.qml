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
    property color accent2: Theme.blue
    property bool motion: Theme.motion

    implicitHeight: 212
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    clip: true
    edge: hover.hovered ? Theme.alpha(card.accent, 0.55) : Theme.stroke
    upper: hover.hovered ? "#1d2c48" : Theme.panelTop
    transform: Translate {
        y: card.motion && hover.hovered ? -3 : 0
        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    Behavior on upper { ColorAnimation { duration: Theme.ms(180) } }
    HoverHandler { id: hover }

    Glow {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -60
        anchors.topMargin: -60
        width: 220; height: 220
        color: card.accent
        strength: hover.hovered ? 0.2 : 0.1
        Behavior on strength { NumberAnimation { duration: Theme.ms(220) } }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 32; Layout.preferredHeight: 32
                radius: 10
                color: Theme.alpha(card.accent, 0.14)
                Icon { anchors.centerIn: parent; name: card.icon; color: card.accent; width: 18; height: 18 }
            }
            Text {
                Layout.fillWidth: true
                text: card.title
                color: Theme.muted
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text {
                    text: card.value < 0 ? "—" : card.value + "%"
                    color: Theme.ink
                    font.pixelSize: 38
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
            }
            RingGauge {
                Layout.preferredWidth: 80
                Layout.preferredHeight: 80
                value: card.value
                accent: card.accent
                accent2: card.accent2
                thickness: 9
            }
        }

        Sparkline {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            points: card.history
            accent: card.accent
        }
    }
}
