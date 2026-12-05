import QtQuick
import QtQuick.Layouts

GlassPanel {
    id: banner
    property string message: ""
    signal activate()

    Layout.fillWidth: true
    implicitHeight: 74
    radius: 18
    edge: Theme.alpha(Theme.amber, 0.45)
    upper: Theme.alpha(Theme.amber, 0.12)
    lower: Theme.alpha(Theme.amber, 0.05)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 16
        spacing: 14
        Rectangle {
            Layout.preferredWidth: 38; Layout.preferredHeight: 38
            radius: 12
            color: Theme.alpha(Theme.amber, 0.16)
            Icon { anchors.centerIn: parent; name: "lock"; color: Theme.amber; width: 20; height: 20 }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { text: "Licence required"; color: Theme.ink; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text {
                Layout.fillWidth: true
                text: banner.message
                color: Theme.muted
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }
        GlassButton {
            primary: true
            text: "Activate"
            iconName: "key"
            onClicked: banner.activate()
        }
    }
}
