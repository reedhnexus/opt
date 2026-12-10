import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    property var selection: []
    property int pageNumber: 0
    readonly property int perPage: 10
    readonly property var filtered: {
        const query = search.text.trim().toLowerCase()
        return backend.installedApps.filter(app =>
            (!removableOnly.checked || app.removable)
            && (!query || (app.name + " " + app.publisher + " " + app.kind).toLowerCase().includes(query)))
    }
    spacing: 10

    Component.onCompleted: backend.refreshInstalledApps()
    onFilteredChanged: pageNumber = Math.max(0, Math.min(pageNumber, Math.ceil(filtered.length / perPage) - 1))

    function setSelected(id, selected) {
        selection = selected ? selection.concat([id]) : selection.filter(value => value !== id)
    }

    function formattedSize(bytes) {
        if (typeof bytes !== "number" || bytes <= 0)
            return "Unknown size"
        return bytes >= 1048576 * 1024 ? "≈ " + (bytes / (1048576 * 1024)).toFixed(1) + " GiB"
             : bytes >= 1048576 ? "≈ " + (bytes / 1048576).toFixed(1) + " MiB"
             : "≈ " + Math.max(1, Math.round(bytes / 1024)) + " KiB"
    }

    LockBanner {
        visible: page.backend.windows && !page.backend.licensed
        message: "Activate a licence to remove selected apps."
        onActivate: page.navigate(3)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 9
        Field {
            id: search
            implicitHeight: 40
            placeholderText: "Search name, publisher or app type"
            Accessible.name: "Search installed apps"
            onTextChanged: page.pageNumber = 0
        }
        CheckBox {
            id: removableOnly
            text: "In-app removal only"
            onToggled: page.pageNumber = 0
        }
        GlassButton {
            text: "Refresh"
            enabled: page.backend.windows && !page.backend.windowsBusy
            onClicked: {
                page.selection = []
                page.backend.refreshInstalledApps()
            }
        }
        GlassButton {
            text: "Review (" + page.selection.length + ")"
            primary: true
            enabled: page.backend.licensed && page.selection.length > 0 && !page.backend.windowsBusy
            onClicked: removal.open()
        }
    }
    Text {
        Layout.fillWidth: true
        text: !page.backend.windows ? "App inventory requires Windows."
              : page.backend.windowsBusy ? "Reading installed apps and estimating package sizes…"
              : page.filtered.length + " apps shown · Sizes are estimates of installed content"
        color: Theme.muted
    }
    Text {
        Layout.fillWidth: true
        visible: text.length > 0 && !page.backend.windowsBusy
        text: page.backend.debloatReport
              ? page.backend.debloatReport + (page.backend.windowsMessage ? "\n" + page.backend.windowsMessage : "")
              : page.backend.windowsMessage
        color: Theme.ink
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: page.filtered.slice(page.pageNumber * page.perPage, (page.pageNumber + 1) * page.perPage)
        GlassPanel {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: rowContents.implicitHeight + 23
            RowLayout {
                id: rowContents
                anchors.fill: parent
                anchors.margins: 11
                spacing: 12
                CheckBox {
                    Layout.preferredWidth: 27
                    visible: row.modelData.removable
                    checked: page.selection.includes(row.modelData.id)
                    enabled: !page.backend.windowsBusy && page.backend.licensed
                    Accessible.name: "Select " + row.modelData.name
                    onToggled: page.setSelected(row.modelData.id, checked)
                }
                Icon {
                    visible: !row.modelData.removable
                    Layout.preferredWidth: 25
                    Layout.preferredHeight: 20
                    color: Theme.muted
                    name: row.modelData.desktopAction ? "disk" : "lock"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        textFormat: Text.PlainText
                        color: Theme.ink
                        elide: Text.ElideRight
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.effect
                        textFormat: Text.PlainText
                        color: Theme.muted
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                    }
                }
                ColumnLayout {
                    Layout.preferredWidth: 100
                    Text { text: row.modelData.kind; color: Theme.cyan; font.pixelSize: 12 }
                    Text { text: page.formattedSize(row.modelData.bytes); color: Theme.muted; font.pixelSize: 12 }
                }
                GlassButton {
                    visible: row.modelData.desktopAction === true
                    enabled: !page.backend.windowsBusy
                    implicitHeight: 34
                    text: "Windows uninstall"
                    onClicked: page.backend.openInstalledApps()
                }
            }
        }
    }

    RowLayout {
        visible: page.filtered.length > page.perPage
        Layout.fillWidth: true
        GlassButton { text: "Previous"; enabled: page.pageNumber > 0; onClicked: --page.pageNumber }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Page " + (page.pageNumber + 1) + " of " + Math.max(1, Math.ceil(page.filtered.length / page.perPage))
            color: Theme.muted
        }
        GlassButton {
            text: "Next"
            enabled: (page.pageNumber + 1) * page.perPage < page.filtered.length
            onClicked: ++page.pageNumber
        }
    }

    Dialog {
        id: removal
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 460
        modal: true
        title: "Remove selected apps?"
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
                text: "Windows removes Store apps for the current account. Desktop MSI removal can affect every user and may show its own dialog. Local app data may be lost."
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
                    text: page.backend.installedApps.filter(app => page.selection.includes(app.id))
                          .map(app => "• " + app.name + "\n  " + app.effect).join("\n")
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
