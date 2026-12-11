import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs as Native

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    property bool maximumRequested: false
    spacing: 14

    function reviewMaximum() {
        if (!backend.windows || !backend.licensed)
            return
        if (backend.prepareMaximumPlaybook())
            playbookReview.open()
        else
            playbookPicker.open()
    }

    function commitSelection() {
        if (profile.value === 0) {
            maximumRequested = false
        } else if (!maximumRequested) {
            maximumRequested = true
            reviewMaximum()
        }
    }

    Component.onCompleted: backend.refreshTuning()

    LockBanner {
        visible: page.backend.windows && !page.backend.licensed
        message: "Activate a licence to use the performance profiles."
        onActivate: page.navigate(3)
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 302
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: "Performance profile"; color: Theme.ink; font.pixelSize: 22; font.weight: Font.Bold }
                Chip {
                    text: profile.value === 1 ? "Adrenaline Maximum" : "Balanced"
                    tone: profile.value === 1 ? Theme.amber : Theme.cyan
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Balanced"; color: Theme.muted; font.weight: Font.DemiBold }
                Item { Layout.fillWidth: true }
                Text { text: "Maximum performance"; color: Theme.muted; font.weight: Font.DemiBold }
            }
            Slider {
                id: profile
                Accessible.name: "Performance profile"
                Layout.fillWidth: true
                from: 0; to: 1; stepSize: 1
                snapMode: Slider.SnapAlways
                live: false
                onMoved: {
                    if (!pressed)
                        Qt.callLater(page.commitSelection)
                }
                onPressedChanged: {
                    if (!pressed)
                        Qt.callLater(page.commitSelection)
                }
                implicitHeight: 39
                property real glassPosition: visualPosition
                Behavior on glassPosition {
                    enabled: Theme.motion
                    NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
                }

                background: Rectangle {
                    x: profile.leftPadding + 8
                    y: (profile.height - height) / 2
                    width: profile.availableWidth - 16
                    height: 10
                    radius: 5
                    color: Theme.alpha(Theme.raised, 0.90)
                    border.width: 1
                    border.color: Theme.stroke
                    Rectangle {
                        x: 1
                        y: 1
                        width: (parent.width - 2) * profile.glassPosition
                        height: parent.height - 2
                        radius: 4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.strokeHi }
                            GradientStop { position: 1; color: Theme.amber }
                        }
                    }
                }

                handle: Rectangle {
                    width: 18
                    height: 34
                    radius: 9
                    x: profile.leftPadding + profile.glassPosition * (profile.availableWidth - width)
                    y: (profile.height - height) / 2
                    scale: profile.pressed && Theme.motion ? 1.12 : 1.0
                    border.width: profile.visualFocus ? 2 : 1
                    border.color: profile.visualFocus ? Theme.ink : Theme.strokeHi
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.reflection }
                        GradientStop { position: 1; color: Theme.raised }
                    }
                    Behavior on scale { NumberAnimation { duration: Theme.ms(180); easing.type: Easing.OutBack } }
                }
            }
            Text {
                Layout.fillWidth: true
                text: profile.value === 0 ? "Use the Windows Balanced power plan and turn on Windows Game Mode. The custom playbook stays inactive."
                    : "Review the ReviOS 26.10 playbook in AME Wizard before starting its Windows changes."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: !page.backend.windows ? "Profiles require Windows."
                        : profile.value === 1 ? ""
                        : (page.backend.windowsBusy ? "Checking Windows settings…" : page.backend.windowsMessage)
                    color: Theme.muted
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                }
                GlassButton {
                    primary: true
                    enabled: page.backend.windows && page.backend.licensed
                             && (profile.value === 1 || !page.backend.windowsBusy)
                    text: profile.value === 1 ? "Review playbook" : "Apply Balanced"
                    onClicked: {
                        if (profile.value === 1)
                            page.reviewMaximum()
                        else
                            page.backend.applyBalanced()
                    }
                }
            }
        }
    }

    GlassPanel {
        Layout.fillWidth: true
        implicitHeight: 83
        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            ColumnLayout {
                Layout.fillWidth: true
                Text { text: "Windows Game Mode"; color: Theme.ink; font.weight: Font.DemiBold }
                Text { text: "Control the Windows gaming setting separately."; color: Theme.muted }
            }
            Toggle {
                Accessible.name: "Windows Game Mode"
                checked: page.backend.tuning.gameMode === true
                enabled: page.backend.windows && page.backend.licensed && !page.backend.windowsBusy
                         && typeof page.backend.tuning.gameMode === "boolean"
                onToggled: {
                    const desired = checked
                    checked = Qt.binding(() => page.backend.tuning.gameMode === true)
                    page.backend.setTuning("gameMode", desired)
                }
            }
        }
    }
    Native.FileDialog {
        id: playbookPicker
        title: "Select your ReviOS 26.10 playbook"
        nameFilters: ["AME playbooks (*.apbx)"]
        onAccepted: {
            if (page.backend.selectMaximumPlaybook(selectedFile))
                playbookReview.open()
        }
    }

    Dialog {
        id: playbookReview
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(500, parent.width - 48)
        modal: true
        title: "Adrenaline Maximum"
        standardButtons: Dialog.Close
        contentItem: ColumnLayout {
            spacing: 12
            Text {
                Layout.fillWidth: true
                text: page.backend.maximumPlaybookName
                textFormat: Text.PlainText
                color: Theme.ink
                font.weight: Font.DemiBold
                elide: Text.ElideMiddle
            }
            Text {
                Layout.fillWidth: true
                text: "ReviOS 26.10 by Revision. In AME Wizard, open the playbook, review its options, and confirm before it changes Windows."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            RowLayout {
                GlassButton {
                    primary: true
                    enabled: page.backend.maximumPlaybookName.length > 0
                    text: "Show playbook folder"
                    onClicked: page.backend.showMaximumPlaybookFolder()
                }
                GlassButton {
                    text: "Choose file"
                    onClicked: {
                        playbookReview.close()
                        playbookPicker.open()
                    }
                }
            }
        }
    }
}
