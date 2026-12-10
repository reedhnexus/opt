import QtQuick
import QtQuick.Layouts

Item {
    id: screen
    required property var backend
    signal appearanceRequested()

    Brand { x: 28; y: 24 }

    GlassButton {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 24
        quiet: true
        text: Theme.dark ? "Light mode" : "Dark mode"
        onClicked: screen.appearanceRequested()
    }

    GlassPanel {
        anchors.centerIn: parent
        width: 460
        height: form.implicitHeight + 68

        ColumnLayout {
            id: form
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 34
            spacing: 11

            Text {
                text: screen.backend.profileExists ? "Welcome back" : "Create your profile"
                color: Theme.ink
                font.pixelSize: 30
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                Layout.bottomMargin: 10
                text: screen.backend.profileExists ? "Sign in with your local profile password."
                                                    : "Your profile is stored on this PC."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            Text {
                text: "Display name"
                visible: !screen.backend.profileExists
                color: Theme.muted
                font.weight: Font.DemiBold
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
            Text { text: "Password"; color: Theme.muted; font.weight: Font.DemiBold }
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
                primary: true
                enabled: !screen.backend.authBusy
                text: screen.backend.authBusy ? "Please wait…"
                      : screen.backend.profileExists ? "Sign in" : "Create profile"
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
                visible: text.length > 0
                color: Theme.rose
                wrapMode: Text.WordWrap
                text: screen.backend.authMessage
            }
        }
        Component.onCompleted: {
            if (screen.backend.profileExists)
                passwordField.forceActiveFocus()
            else
                nameField.forceActiveFocus()
        }
    }
}
