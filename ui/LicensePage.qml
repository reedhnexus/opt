import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    property bool confirmRemove: false
    readonly property bool active: backend.licensed
    readonly property bool paused: backend.licensePaused === true
    readonly property color tone: active ? Theme.mint : Theme.amber

    spacing: 16

    Connections {
        target: page.backend
        function onLicenseChanged() {
            if (page.backend.licensed)
                keyArea.text = ""
            page.confirmRemove = false
        }
    }
    Timer { id: confirmTimer; interval: 3500; onTriggered: page.confirmRemove = false }

    // Status header
    GlassPanel {
        Layout.fillWidth: true
        Layout.preferredHeight: 150
        radius: 26
        clip: true
        edge: Theme.alpha(page.tone, 0.45)
        upper: Theme.alpha(page.tone, 0.16)

        Glow {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: -90
            width: 420; height: 420
            color: page.tone
            strength: 0.28
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 30
            anchors.rightMargin: 30
            spacing: 22
            Rectangle {
                Layout.preferredWidth: 72; Layout.preferredHeight: 72
                radius: 22
                color: Theme.alpha(page.tone, 0.16)
                border.width: 1
                border.color: Theme.alpha(page.tone, 0.5)
                Icon {
                    anchors.centerIn: parent
                    name: page.active ? "shield" : "lock"
                    color: page.tone
                    width: 34; height: 34
                    weight: 1.7
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: page.active ? page.backend.licenseTier + " licence active" : (page.paused ? "Licence paused" : "No active licence")
                    color: Theme.ink
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: page.active
                          ? "Optimization features are unlocked on this PC."
                          : "Monitoring is free. Power plans and Windows tools need a licence."
                    color: Theme.muted
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    spacing: 8
                    Chip { text: page.active ? "Active" : (page.paused ? "Paused" : "Locked"); tone: page.tone }
                    Chip {
                        visible: page.active && page.backend.licenseDaysLeft >= 0
                                 && page.backend.licenseDaysLeft <= 14
                        text: "Expires in " + page.backend.licenseDaysLeft + (page.backend.licenseDaysLeft === 1 ? " day" : " days")
                        tone: Theme.amber
                        icon: "clock"
                    }
                }
            }
        }
    }

    // Details
    GlassPanel {
        visible: page.active || page.paused
        Layout.fillWidth: true
        implicitHeight: detailsColumn.implicitHeight + 36
        radius: 20
        ColumnLayout {
            id: detailsColumn
            anchors.fill: parent
            anchors.margins: 18
            spacing: 0
            Repeater {
                model: [
                    { label: "Licensed to", value: page.backend.licenseHolder || "—" },
                    { label: "Plan", value: page.backend.licenseTier },
                    { label: "Expires", value: page.backend.licenseExpiry },
                    { label: "Licence ID", value: page.backend.licenseId }
                ]
                RowLayout {
                    id: detailRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    Text {
                        Layout.preferredWidth: 140
                        text: detailRow.modelData.label
                        color: Theme.dim
                        font.pixelSize: 13
                    }
                    Text {
                        Layout.fillWidth: true
                        text: detailRow.modelData.value
                        color: Theme.ink
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: statusControls.implicitHeight + 24
        RowLayout {
            id: statusControls
            anchors.fill: parent
            anchors.margins: 12
            Text {
                Layout.fillWidth: true
                text: "Import a signed Pause or Resume code from your licence issuer."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            GlassButton {
                text: "Licence status update"
                onClicked: statusDialog.open()
            }
            GlassButton {
                visible: page.active || page.paused
                text: "Copy licence ID"
                onClicked: page.backend.copyLicenseId()
            }
        }
    }

    Dialog {
        id: statusDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(490, parent.width - 48)
        title: "Licence status update"
        standardButtons: Dialog.Close
        onClosed: statusCode.clear()
        contentItem: ColumnLayout {
            spacing: 10
            TextArea {
                id: statusCode
                Layout.fillWidth: true
                Layout.preferredHeight: 90
                placeholderText: "PVOPSTATUS1.…"
                wrapMode: TextEdit.WrapAnywhere
                color: Theme.ink
                Accessible.name: "Licence status code"
            }
            GlassButton {
                text: "Import status code"
                primary: true
                enabled: statusCode.text.trim().length > 0
                onClicked: {
                    page.backend.importLicenseStatus(statusCode.text)
                    statusDialog.close()
                }
            }
        }
    }

    // Activation
    GlassPanel {
        visible: !page.active
        Layout.fillWidth: true
        implicitHeight: activateColumn.implicitHeight + 40
        radius: 20
        ColumnLayout {
            id: activateColumn
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12
            Text { text: "Activate your licence"; color: Theme.ink; font.pixelSize: 18; font.weight: Font.DemiBold }
            Text {
                Layout.fillWidth: true
                text: "Paste the licence key you received for Phantom Optimiser. Activation works offline."
                color: Theme.muted
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 104
                clip: true
                background: Rectangle {
                    radius: 12
                    color: keyArea.activeFocus ? Theme.panelTop : Theme.bg1
                    border.width: keyArea.activeFocus ? 2 : 1
                    border.color: keyArea.activeFocus ? Theme.cyan : Theme.stroke
                }
                TextArea {
                    id: keyArea
                    padding: 14
                    wrapMode: TextEdit.WrapAnywhere
                    color: Theme.ink
                    placeholderText: "PVOP1.…"
                    placeholderTextColor: Theme.dim
                    selectionColor: Theme.action
                    selectedTextColor: Theme.actionText
                    font.family: "Consolas"
                    font.pixelSize: 13
                    background: null
                    Accessible.name: "Licence key"
                }
            }
            RowLayout {
                spacing: 10
                GlassButton {
                    primary: true
                    iconName: "key"
                    text: "Activate licence"
                    implicitWidth: 190
                    enabled: keyArea.text.trim().length > 0
                    onClicked: page.backend.activateLicense(keyArea.text)
                }
                GlassButton {
                    iconName: "paste"
                    text: "Paste"
                    onClicked: { keyArea.forceActiveFocus(); keyArea.paste() }
                }
                GlassButton {
                    quiet: true
                    text: "Clear"
                    visible: keyArea.text.length > 0
                    onClicked: keyArea.clear()
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: page.backend.licenseMessage
                color: Theme.rose
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                Accessible.role: Accessible.StaticText
            }
        }
    }

    // Machine ID
    GlassPanel {
        Layout.fillWidth: true
        Layout.preferredHeight: 92
        radius: 20
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 18
            spacing: 14
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text { text: "Machine ID"; color: Theme.dim; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 1 }
                Text {
                    text: page.backend.machineId.slice(0, 4) + "........"
                    color: Theme.ink
                    font.family: "Consolas"
                    font.pixelSize: 20
                    font.letterSpacing: 1.5
                    Accessible.name: "Machine ID " + text
                }
                Text {
                    Layout.fillWidth: true
                    text: "Copy the full Machine ID if you need a device-bound licence."
                    color: Theme.muted
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }
            GlassButton { iconName: "copy"; text: "Copy"; onClicked: page.backend.copyMachineId() }
        }
    }

    RowLayout {
        visible: page.active || page.paused
        Layout.topMargin: 2
        GlassButton {
            quiet: true
            iconName: "logout"
            implicitWidth: 200
            text: page.confirmRemove ? "Click again to confirm" : "Remove licence"
            onClicked: {
                if (page.confirmRemove) {
                    page.backend.removeLicense()
                } else {
                    page.confirmRemove = true
                    confirmTimer.restart()
                }
            }
        }
    }
}
