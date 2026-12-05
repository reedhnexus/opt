import QtQuick
import QtQuick.Layouts

Item {
    id: screen
    required property var backend
    signal motionRequested(bool enabled)

    Brand { x: 40; y: 30 }

    RowLayout {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 32
        spacing: 12
        Text { text: "Animations"; color: Theme.muted; font.pixelSize: 13 }
        Toggle {
            checked: Theme.motion
            onToggled: screen.motionRequested(checked)
            Accessible.name: "Animations"
        }
    }

    GlassPanel {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 26
        width: Math.min(parent.width - 96, 960)
        height: Math.min(parent.height - 150, 540)
        radius: 30
        clip: true
        edge: "#2d4670"

        // Left: showcase
        Rectangle {
            id: showcase
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * 0.5
            gradient: Gradient {
                GradientStop { position: 0; color: "#233a62" }
                GradientStop { position: 0.55; color: "#142641" }
                GradientStop { position: 1; color: "#0d1b31" }
            }
            Glow {
                anchors.centerIn: orb
                width: orb.width * 1.5; height: width
                color: Theme.blue
                strength: 0.28
            }
            Orb {
                id: orb
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -42
                width: Math.min(parent.width - 24, 400)
                height: width
                pointerX: Theme.motion && hover.hovered ? hover.point.position.x / showcase.width * 2 - 1 : 0
                pointerY: Theme.motion && hover.hovered ? hover.point.position.y / showcase.height * 2 - 1 : 0
                Behavior on pointerX { NumberAnimation { duration: 140 } }
                Behavior on pointerY { NumberAnimation { duration: 140 } }
            }
            HoverHandler { id: hover }
            Column {
                x: 30
                width: parent.width - 60
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 32
                spacing: 8
                Text {
                    text: "Play at your peak."
                    color: Theme.ink
                    font.pixelSize: 32
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: "Live system telemetry, one-click performance tuning and Windows gaming tools."
                    color: Theme.muted
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: Theme.stroke
            }
        }

        // Right: form
        Item {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: parent.width * 0.5

            ColumnLayout {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 42
                spacing: 12

                Chip {
                    text: screen.backend.licensed ? "Licensed · " + screen.backend.licenseTier : "Unlicensed"
                    tone: screen.backend.licensed ? Theme.mint : Theme.amber
                    Layout.bottomMargin: 6
                }
                Text {
                    Layout.fillWidth: true
                    text: screen.backend.profileExists ? "Welcome back" : "Create your profile"
                    color: Theme.ink
                    font.pixelSize: 32
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 10
                    text: screen.backend.profileExists ? "Sign in with your local profile password."
                                                       : "Your profile is stored only on this PC."
                    color: Theme.muted
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                Text {
                    text: "Display name"
                    visible: !screen.backend.profileExists
                    color: Theme.muted; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                Field {
                    id: nameField
                    visible: !screen.backend.profileExists
                    enabled: !screen.backend.authBusy
                    placeholderText: "Your name"
                    maximumLength: 32
                    Accessible.name: "Display name"
                    onAccepted: passwordField.forceActiveFocus()
                }
                Text { text: "Password"; color: Theme.muted; font.pixelSize: 13; font.weight: Font.DemiBold }
                Field {
                    id: passwordField
                    enabled: !screen.backend.authBusy
                    revealable: true
                    maximumLength: 128
                    placeholderText: screen.backend.profileExists ? "Enter password" : "At least 12 characters"
                    Accessible.name: "Password"
                    onAccepted: authButton.clicked()
                }
                GlassButton {
                    id: authButton
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    implicitHeight: 50
                    primary: true
                    enabled: !screen.backend.authBusy
                    text: screen.backend.authBusy ? "Please wait…"
                          : (screen.backend.profileExists ? "Sign in" : "Create profile")
                    onClicked: {
                        if (!enabled)
                            return
                        screen.backend.authenticate(nameField.text, passwordField.text)
                        if (screen.backend.authBusy)
                            passwordField.clear()
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 34
                    color: Theme.rose
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    text: screen.backend.authMessage
                    Accessible.role: Accessible.StaticText
                }
            }
            Component.onCompleted: {
                if (screen.backend.profileExists) passwordField.forceActiveFocus()
                else nameField.forceActiveFocus()
            }
        }
    }
}
