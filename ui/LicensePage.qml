import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    property bool confirmRemove: false
    readonly property bool active: backend.licensed
    readonly property bool revoked: backend.licenseRevoked === true
    readonly property bool paused: backend.licensePaused === true
    readonly property color tone: active ? Theme.mint : Theme.amber

    spacing: 16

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
                    text: page.active ? page.backend.licenseTier + " licence active" : (page.revoked ? "Licence revoked" : page.paused ? "Licence paused"
                        : page.backend.licenseId ? "Licence verification needed" : "No active licence")
                    color: Theme.ink
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: page.active
                          ? "Optimization features are unlocked on this PC."
                          : page.revoked ? "Your issuer revoked this licence. Enter a different key to unlock optimization."
                          : page.backend.licenseId && !page.paused ? "Connect to the internet to verify this licence."
                          : "Monitoring is free. Power plans and Windows tools need a licence."
                    color: Theme.muted
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    spacing: 8
                    Chip { text: page.active ? "Active" : (page.revoked ? "Revoked" : page.paused ? "Paused" : "Locked"); tone: page.tone }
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
        visible: !!page.backend.licenseId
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

    GlassButton {
        primary: !page.active
        iconName: "key"
        text: "Enter licence code"
        onClicked: codeDialog.open()
    }

    Dialog {
        id: codeDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(460, parent.width - 48)
        modal: true
        title: "Enter licence code"
        property string errorMessage: ""
        onClosed: {
            keyArea.clear()
            errorMessage = ""
        }
        contentItem: ColumnLayout {
            spacing: 10
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                clip: true
                TextArea {
                    id: keyArea
                    placeholderText: "Paste the code from your licence issuer"
                    Accessible.name: "Licence code"
                    wrapMode: TextEdit.WrapAnywhere
                    color: Theme.ink
                    onTextChanged: codeDialog.errorMessage = ""
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: codeDialog.errorMessage
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                color: Theme.rose
            }
            RowLayout {
                GlassButton {
                    primary: true
                    text: "Apply code"
                    enabled: keyArea.text.trim().length > 0
                    onClicked: {
                        const error = page.backend.submitLicenseCode(keyArea.text)
                        keyArea.clear()
                        if (error.length === 0)
                            codeDialog.close()
                        else
                            codeDialog.errorMessage = error
                    }
                }
                GlassButton { text: "Close"; onClicked: codeDialog.close() }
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
        visible: !!page.backend.licenseId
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
