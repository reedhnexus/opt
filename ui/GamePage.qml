import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    readonly property bool maximumActive: backend.tuning.maximum === true
    readonly property bool profileReady: typeof backend.tuning.maximum === "boolean"
    spacing: 14

    function commitSelection() {
        const selectedMaximum = profile.value === 1
        if (!backend.windowsBusy && profileReady && selectedMaximum !== maximumActive
                && (!selectedMaximum || backend.licensed)) {
            backend.setMaximumProfile(selectedMaximum)
        }
    }

    Component.onCompleted: backend.refreshTuning()

    Connections {
        target: page.backend
        function onWindowsChanged() {
            if (!page.backend.windowsBusy && !profile.pressed)
                profile.value = page.maximumActive ? 1 : 0
        }
    }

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
                    text: profile.value === 1 ? "Phantom Maximum" : "Balanced"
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
                value: page.maximumActive ? 1 : 0
                enabled: page.backend.windows && !page.backend.windowsBusy && page.profileReady
                         && (page.backend.licensed || page.maximumActive)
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
                text: profile.value === 0 ? "Moving back from Maximum restores your previous Windows settings."
                    : "Runs the bundled playbook. Preset tweaks and optional app removal are available in Tweaks."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: !page.backend.windows ? "Profiles require Windows."
                        : (page.backend.windowsBusy ? "Working on Windows settings…" : page.backend.windowsMessage)
                    color: Theme.muted
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                }
                GlassButton {
                    primary: true
                    visible: profile.value === 0
                    enabled: page.backend.windows && page.backend.licensed && !page.backend.windowsBusy
                    text: "Apply Windows Balanced"
                    onClicked: page.backend.applyBalanced()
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
    Flow {
        Layout.fillWidth: true
        spacing: 8
        GlassButton {
            text: "Phantom Playbook"
            onClicked: phantomWizard.openFor(false)
        }
        GlassButton {
            text: "Phantom Manager"
            onClicked: phantomWizard.openFor(true)
        }
    }

    PhantomPlaybookWizard {
        id: phantomWizard
        backend: page.backend
        canApplyProfile: page.backend.windows && page.backend.licensed
                         && !page.backend.windowsBusy && page.profileReady && !page.maximumActive
        profileUnavailableReason: !page.backend.windows ? "The performance profile requires Windows."
            : !page.backend.licensed ? "An active Phantom licence is required."
            : page.backend.windowsBusy ? "Windows settings are being checked."
            : !page.profileReady ? "The current profile could not be read. Reopen Game Mode to retry."
            : page.maximumActive ? "Phantom Maximum is already active." : ""
        onApplyRequested: page.backend.setMaximumProfile(true)
    }

}
