import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs as Native
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    readonly property bool elevated: backend.tuning.elevated === true
    readonly property bool ready: backend.tuning.elevated !== undefined
    spacing: 10

    function setTweak(key, checked) {
        if (key === "hypervisor" || (key === "storage" && checked)) {
            confirmTweak.key = key
            confirmTweak.requestedState = checked
            confirmTweak.open()
        } else {
            backend.setTuning(key, checked)
        }
    }

    Component.onCompleted: backend.refreshTuning()

    LockBanner {
        visible: page.backend.windows && !page.backend.licensed
        message: "Activate a licence to apply Windows tweaks."
        onActivate: page.navigate(3)
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: !page.backend.windows ? "Tweaks require Windows."
                : page.backend.windowsBusy ? "Reading or applying Windows settings…"
                : page.backend.windowsMessage || (page.elevated ? "Administrator session"
                    : "Diagnostic policy, background apps, and hypervisor settings require administrator access.")
            color: Theme.muted
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
        }
        GlassButton {
            visible: page.backend.windows
            enabled: !page.backend.windowsBusy
            implicitHeight: 36
            text: "Refresh"
            onClicked: page.backend.refreshTuning()
        }
    }

    Repeater {
        model: [
            { key: "telemetry", title: "Limit diagnostic data", icon: "shield", admin: true,
              detail: "Limit optional Windows telemetry. The minimum Windows requires depends on the edition." },
            { key: "background", title: "Reduce background activity", icon: "pulse", admin: true,
              detail: "Restrict background activity for Windows apps. Some notifications may be delayed." },
            { key: "storage", title: "Optimize storage", icon: "disk", admin: false,
              detail: "Turn on Storage Sense with your existing Windows cleanup rules." },
            { key: "gpu", title: "Prefer the power-saving GPU", icon: "cpu", admin: false,
              detail: "Choose a desktop app to prefer the GPU Windows identifies as power-saving, usually the integrated GPU." },
            { key: "hypervisor", title: "Disable Windows hypervisor at boot", icon: "power", admin: true,
              detail: "Changes Windows boot configuration. Restart required." },
            { key: "capture", title: "Disable background game capture", icon: "game", admin: false,
              detail: "Turn off Windows’ background clip recording. Manual capture remains available." },
            { key: "transparency", title: "Reduce Windows transparency", icon: "overview", admin: false,
              detail: "Turn off transparency effects in supported Windows surfaces. Adrenaline’s theme stays independent." },
            { key: "suggestions", title: "Disable Windows tips", icon: "settings", admin: true,
              detail: "Set the Windows tips policy on supported editions." }
        ]

        GlassPanel {
            id: card
            required property var modelData
            readonly property var value: page.backend.tuning[modelData.key]
            readonly property bool active: value === true
            readonly property bool gpu: modelData.key === "gpu"
            readonly property bool blocked: modelData.key === "storage" && page.backend.tuning.storageManaged === true
            Layout.fillWidth: true
            implicitHeight: cardContents.implicitHeight + 24

            RowLayout {
                id: cardContents
                anchors.fill: parent
                anchors.margins: 12
                spacing: 13
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 35
                    Layout.preferredHeight: 35
                    radius: 8
                    color: Theme.raised
                    Icon { anchors.centerIn: parent; name: card.modelData.icon; color: Theme.cyan; width: 19; height: 19 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        text: card.modelData.title
                        color: Theme.ink
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: card.blocked ? "Controlled by Windows policy." : card.modelData.detail
                        color: Theme.muted
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        visible: card.gpu
                        Layout.fillWidth: true
                        GlassButton {
                            implicitHeight: 32
                            text: "Choose app…"
                            enabled: page.backend.windows && !page.backend.windowsBusy
                            onClicked: executablePicker.open()
                        }
                        Text {
                            Layout.fillWidth: true
                            text: page.backend.graphicsTarget || "No executable selected"
                            color: Theme.muted
                            font.pixelSize: 12
                            elide: Text.ElideMiddle
                            textFormat: Text.PlainText
                        }
                    }
                }
                Toggle {
                    checked: card.active
                    Accessible.name: card.modelData.title
                    enabled: page.backend.windows && page.backend.licensed && page.ready
                             && !page.backend.windowsBusy && !card.blocked
                             && (!card.modelData.admin || page.elevated)
                             && (!card.gpu || page.backend.graphicsTarget.length > 0)
                             && typeof card.value === "boolean"
                    onToggled: {
                        const desired = checked
                        checked = Qt.binding(() => card.active)
                        page.setTweak(card.modelData.key, desired)
                    }
                }
            }
        }
    }

    Native.FileDialog {
        id: executablePicker
        title: "Choose a desktop executable"
        nameFilters: ["Windows executables (*.exe)"]
        onAccepted: page.backend.setGraphicsTarget(selectedFile)
    }

    Dialog {
        id: confirmTweak
        property string key: ""
        property bool requestedState: false
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 480
        modal: true
        title: key === "storage" ? "Turn on Storage Sense"
             : requestedState ? "Disable hypervisor launch" : "Restore automatic hypervisor launch"
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAccepted: page.backend.setTuning(key, requestedState)
        contentItem: Text {
            color: Theme.ink
            wrapMode: Text.WordWrap
            text: confirmTweak.key === "storage"
                  ? "Windows can automatically clean up files according to your existing Storage Sense rules. Turn it on?"
                  : confirmTweak.requestedState
                    ? "After a restart, WSL 2, Hyper-V, Windows Sandbox, and protections such as Memory Integrity may stop working. Apply this boot change?"
                    : "Windows will use automatic hypervisor launch again after a restart. Apply this boot change?"
        }
    }
}
