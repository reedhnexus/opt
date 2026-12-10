import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    spacing: 14

    Component.onCompleted: backend.refreshTuning()

    LockBanner {
        visible: page.backend.windows && !page.backend.licensed
        message: "Activate a licence to apply the Balanced profile."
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
                    text: profile.value === 1 ? "Playbook unavailable" : "Balanced"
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
                implicitHeight: 32
                background: Rectangle {
                    x: profile.leftPadding
                    y: (profile.height - height) / 2
                    width: profile.availableWidth
                    height: 8
                    radius: 4
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.cyan }
                        GradientStop { position: 0.55; color: Theme.blue }
                        GradientStop { position: 1; color: Theme.amber }
                    }
                }
                handle: Rectangle {
                    width: 11
                    height: 26
                    radius: 5
                    x: profile.leftPadding + profile.visualPosition * (profile.availableWidth - width)
                    y: (profile.height - height) / 2
                    color: profile.value === 1 ? Theme.amber : Theme.cyan
                    border.color: Theme.ink
                    border.width: profile.visualFocus ? 2 : 1
                    Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
                }
            }
            Text {
                Layout.fillWidth: true
                text: profile.value === 0 ? "Use the Windows Balanced power plan and turn on Windows Game Mode. The custom playbook stays inactive."
                    : "Maximum performance will apply the Purvansh playbook when it becomes available. Previewing this profile makes no Windows changes."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: !page.backend.windows ? "Profiles require Windows."
                        : (page.backend.windowsBusy ? "Checking Windows settings…" : page.backend.windowsMessage)
                    color: Theme.muted
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                }
                GlassButton {
                    primary: true
                    enabled: profile.value === 0 && page.backend.windows && page.backend.licensed && !page.backend.windowsBusy
                    text: profile.value === 1 ? "Playbook coming soon" : "Apply Balanced"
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
}
