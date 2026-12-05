import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    property var cpuHistory: []
    property var memHistory: []
    property var diskHistory: []
    signal navigate(int target)

    spacing: 18

    GlassPanel {
        id: hero
        Layout.fillWidth: true
        Layout.preferredHeight: 272
        radius: 26
        clip: true
        edge: "#2d4670"
        upper: "#25406a"
        lower: "#101f38"

        Glow {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: -120
            width: 640; height: 640
            color: Theme.cyan
            strength: 0.2
        }
        Orb {
            width: Math.min(360, parent.width * 0.5)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: -6
            pointerX: Theme.motion && heroHover.hovered ? heroHover.point.position.x / hero.width * 2 - 1 : 0
            pointerY: Theme.motion && heroHover.hovered ? heroHover.point.position.y / hero.height * 2 - 1 : 0
            Behavior on pointerX { NumberAnimation { duration: 150 } }
            Behavior on pointerY { NumberAnimation { duration: 150 } }
        }
        HoverHandler { id: heroHover }

        ColumnLayout {
            x: 30
            width: parent.width * 0.58 - 30
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Chip {
                text: page.backend.licensed ? "Optimization unlocked" : "Optimization locked"
                tone: page.backend.licensed ? Theme.mint : Theme.amber
                icon: page.backend.licensed ? "check" : "lock"
            }
            Text {
                Layout.fillWidth: true
                text: page.backend.licensed ? "Ready to optimize" : "Unlock peak performance"
                color: Theme.ink
                font.pixelSize: width >= 380 ? 40 : 32
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true
                text: page.backend.licensed
                      ? "Switch to the fastest Windows power plan in one click. Your previous plan is saved so you can undo it any time."
                      : "Live monitoring is free. Activate a licence to apply performance optimizations."
                color: Theme.muted
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            RowLayout {
                spacing: 10
                Layout.topMargin: 4
                GlassButton {
                    primary: !page.backend.licensed
                    locked: !page.backend.licensed
                    iconName: page.backend.licensed ? "sparkle" : ""
                    text: page.backend.licensed ? "Optimize now" : "Activate licence"
                    implicitWidth: 176
                    onClicked: page.backend.licensed ? page.backend.optimizeNow() : page.navigate(3)
                }
                GlassButton {
                    quiet: true
                    text: "Power plans"
                    onClicked: page.navigate(1)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        MetricCard {
            title: "CPU load"
            icon: "cpu"
            value: page.backend.cpu
            detail: "Total processor usage"
            history: page.cpuHistory
        }
        MetricCard {
            title: "Memory"
            icon: "memory"
            accent: Theme.violet
            accent2: Theme.blue
            value: page.backend.memory
            detail: page.backend.memoryLabel
            history: page.memHistory
        }
        MetricCard {
            title: "System drive"
            icon: "disk"
            accent: Theme.mint
            accent2: Theme.cyan
            value: page.backend.disk
            detail: page.backend.diskLabel
            history: page.diskHistory
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14

        GlassPanel {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 84
            radius: 18
            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14
                Rectangle {
                    Layout.preferredWidth: 40; Layout.preferredHeight: 40
                    radius: 12
                    color: Theme.alpha(Theme.cyan, 0.13)
                    Icon { anchors.centerIn: parent; name: "power"; color: Theme.cyan; width: 20; height: 20 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: "Active power plan"; color: Theme.ink; font.pixelSize: 15; font.weight: Font.DemiBold }
                    Text {
                        Layout.fillWidth: true
                        text: page.backend.activePlan || "Unavailable"
                        color: Theme.muted
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                }
                GlassButton { text: "Manage"; onClicked: page.navigate(1) }
            }
        }

        GlassPanel {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 84
            radius: 18
            edge: page.backend.licensed ? Theme.alpha(Theme.mint, 0.35) : Theme.alpha(Theme.amber, 0.4)
            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14
                Rectangle {
                    Layout.preferredWidth: 40; Layout.preferredHeight: 40
                    radius: 12
                    color: Theme.alpha(page.backend.licensed ? Theme.mint : Theme.amber, 0.14)
                    Icon {
                        anchors.centerIn: parent
                        name: page.backend.licensed ? "shield" : "lock"
                        color: page.backend.licensed ? Theme.mint : Theme.amber
                        width: 20; height: 20
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text {
                        text: page.backend.licensed ? page.backend.licenseTier + " licence" : "No licence"
                        color: Theme.ink; font.pixelSize: 15; font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: page.backend.licensed ? "Expires: " + page.backend.licenseExpiry
                                                    : "Activate to enable optimization"
                        color: Theme.muted
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                }
                GlassButton {
                    text: page.backend.licensed ? "Details" : "Activate"
                    primary: !page.backend.licensed
                    onClicked: page.navigate(3)
                }
            }
        }
    }
}
