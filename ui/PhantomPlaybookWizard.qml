import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts

Dialog {
    id: wizard
    required property var backend
    required property bool canApplyProfile
    signal applyRequested()
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(560, parent.width - 48)
    height: Math.min(implicitHeight, parent.height - 48)
    contentHeight: layout.implicitHeight
    title: "Phantom Playbook"
    modal: true

    property string wallpaperMessage: ""
    onOpened: wallpaperMessage = ""

    Dialogs.FileDialog {
        id: wallpaperBackup
        title: "Save current wallpaper"
        fileMode: Dialogs.FileDialog.SaveFile
        nameFilters: ["PNG images (*.png)"]
        defaultSuffix: "png"
        onAccepted: wizard.wallpaperMessage = wizard.backend.saveCurrentWallpaper(selectedFile)
    }

    contentItem: ScrollView {
        id: scroll
        contentWidth: availableWidth
        contentHeight: layout.implicitHeight
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            id: layout
            width: scroll.availableWidth
            spacing: 10

            Text {
                text: "Phantom Maximum"
                color: Theme.ink
                font.pixelSize: 19
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                text: "Turns on Game Mode, selects a performance power plan, and turns off background capture and transparency. It also removes any optional apps you selected in Tweaks."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            GlassButton {
                text: "Apply Phantom Playbook"
                primary: true
                enabled: wizard.canApplyProfile
                onClicked: {
                    wizard.applyRequested()
                    wizard.close()
                }
            }

            Text {
                Layout.topMargin: 8
                text: "Desktop wallpaper"
                color: Theme.ink
                font.pixelSize: 19
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                text: "Your wallpaper stays as it is by default. You can switch to Phantom or save a copy of the current image before reinstalling Windows."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            Image {
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                source: "qrc:/ui/wallpaper/phantom.jpg"
                sourceSize.width: 650
                fillMode: Image.PreserveAspectCrop
                clip: true
                Accessible.name: "Phantom wallpaper preview"
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                GlassButton {
                    text: "Use Phantom wallpaper"
                    enabled: wizard.backend.windows
                    onClicked: wizard.wallpaperMessage = wizard.backend.applyPhantomWallpaper()
                }
                GlassButton {
                    text: "Save current wallpaper"
                    enabled: wizard.backend.windows
                    onClicked: wallpaperBackup.open()
                }
                GlassButton {
                    text: "Windows Personalization"
                    quiet: true
                    enabled: wizard.backend.windows
                    onClicked: {
                        if (!wizard.backend.openWallpaperSettings())
                            wizard.wallpaperMessage = "Could not open Windows Personalization."
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: wizard.wallpaperMessage
                color: Theme.ink
                wrapMode: Text.WordWrap
                Accessible.role: Accessible.StaticText
            }
            Text {
                Layout.fillWidth: true
                text: "For Atlas OS, use the official installer to review its security choices. After setup, use the Phantom wallpaper or restore your saved image in Windows Personalization."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                GlassButton {
                    text: "Official Atlas setup"
                    iconName: "external"
                    onClicked: Qt.openUrlExternally("https://atlasos.net/docs/install/")
                }
                GlassButton {
                    text: "Close"
                    quiet: true
                    onClicked: wizard.close()
                }
            }
        }
    }
}
