import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    property var selection: []
    spacing: 10

    Component.onCompleted: backend.refreshRemovableApps()

    function setSelected(id, selected) {
        selection = selected ? selection.concat([id]) : selection.filter(value => value !== id)
    }

    LockBanner {
        visible: page.backend.windows && !page.backend.licensed
        message: "Activate a licence to remove selected apps."
        onActivate: page.navigate(3)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 9
        Text {
            Layout.fillWidth: true
            text: !page.backend.windows ? "Debloat requires Windows."
                : page.backend.windowsBusy ? "Checking installed apps…"
                : page.backend.removableApps.length + " optional apps available · " + page.selection.length + " selected"
            color: Theme.muted
        }
        GlassButton {
            text: "Refresh"
            visible: page.backend.windows
            enabled: !page.backend.windowsBusy
            onClicked: {
                page.selection = []
                page.backend.refreshRemovableApps()
            }
        }
        GlassButton {
            text: "Review removal"
            primary: true
            enabled: page.backend.licensed && page.selection.length > 0 && !page.backend.windowsBusy
            onClicked: removal.open()
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: page.backend.debloatReport || page.backend.windowsMessage
        color: Theme.ink
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: page.backend.removableApps
        GlassPanel {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 52
            CheckBox {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                text: modelData.name
                checked: page.selection.includes(modelData.id)
                enabled: !page.backend.windowsBusy && page.backend.licensed
                onToggled: page.setSelected(modelData.id, checked)
            }
        }
    }

    Dialog {
        id: removal
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 465
        modal: true
        title: "Remove selected apps?"
        standardButtons: Dialog.Cancel
        footer: DialogButtonBox {
            Button { text: "Cancel"; DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            Button { text: "Remove apps"; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
        }
        onAccepted: {
            page.backend.removeApps(page.selection)
            page.selection = []
        }
        contentItem: ColumnLayout {
            spacing: 10
            Text {
                Layout.fillWidth: true
                text: "These apps will be removed from the current Windows account. Local app data may be lost."
                color: Theme.ink
                wrapMode: Text.WordWrap
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(names.implicitHeight + 10, 230)
                contentWidth: availableWidth
                clip: true
                Text {
                    id: names
                    width: parent.width
                    color: Theme.muted
                    text: page.backend.removableApps.filter(app => page.selection.includes(app.id))
                          .map(app => "• " + app.name).join("\n")
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
