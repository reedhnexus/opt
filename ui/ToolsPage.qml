import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    spacing: 14

    LockBanner {
        visible: !page.backend.licensed
        message: "Windows tool shortcuts are part of optimization. Activate a licence to unlock them."
        onActivate: page.navigate(3)
    }

    Text {
        Layout.fillWidth: true
        text: page.backend.windows ? "Manage these features directly in Windows Settings."
                                   : "These tools require Windows."
        color: Theme.muted
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: [
            { name: "Startup apps", key: "startup", icon: "pulse", tone: "cyan",
              detail: "Review which apps start when you sign in." },
            { name: "Game Mode", key: "gaming", icon: "sparkle", tone: "violet",
              detail: "Review the Windows gaming settings for this PC." },
            { name: "Storage cleanup", key: "storage", icon: "disk", tone: "mint",
              detail: "Review temporary files and storage usage before removing anything." }
        ]
        GlassPanel {
            id: tool
            required property var modelData
            readonly property color accent: modelData.tone === "violet" ? Theme.violet
                                            : (modelData.tone === "mint" ? Theme.mint : Theme.cyan)
            Layout.fillWidth: true
            Layout.preferredHeight: 100
            radius: 18
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 18
                spacing: 16
                Rectangle {
                    Layout.preferredWidth: 46; Layout.preferredHeight: 46
                    radius: 14
                    color: Theme.alpha(tool.accent, 0.14)
                    Icon { anchors.centerIn: parent; name: tool.modelData.icon; color: tool.accent; width: 22; height: 22 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text { text: tool.modelData.name; color: Theme.ink; font.pixelSize: 17; font.weight: Font.DemiBold }
                    Text {
                        Layout.fillWidth: true
                        text: tool.modelData.detail
                        color: Theme.muted
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
                GlassButton {
                    enabled: page.backend.windows
                    locked: page.backend.windows && !page.backend.licensed
                    iconName: page.backend.licensed ? "external" : ""
                    text: "Open settings"
                    implicitWidth: 168
                    onClicked: page.backend.licensed ? page.backend.openSettings(tool.modelData.key)
                                                     : page.navigate(3)
                }
            }
        }
    }
}
