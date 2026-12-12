import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts

Dialog {
    id: wizard
    required property var backend
    required property bool canApplyProfile
    required property string profileUnavailableReason
    property string compatibilityMessage: ""
    readonly property bool setupAvailable: atlasSetup && compatibilityMessage.length === 0
    signal applyRequested()
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(560, parent.width - 48)
    height: Math.min(implicitHeight, parent.height - 48)
    contentHeight: layout.implicitHeight
    title: atlasSetup ? "Phantom Manager" : "Phantom Playbook"
    modal: true

    property bool atlasSetup: false
    property bool showManagerRetry: false
    property string linkMessage: ""
    property string wallpaperMessage: ""

    function openFor(prepareAtlas) {
        atlasSetup = prepareAtlas
        compatibilityMessage = prepareAtlas ? backend.phantomManagerCompatibility() : ""
        showManagerRetry = false
        linkMessage = ""
        wallpaperMessage = ""
        scroll.contentItem.contentY = 0
        open()
    }

    Connections {
        target: wizard.backend
        ignoreUnknownSignals: true
        function onManagerDownloadFinished(error) {
            wizard.linkMessage = error || "Phantom Manager is ready. Select Open setup."
            wizard.showManagerRetry = error.length > 0
        }
    }

    Dialogs.FileDialog {
        id: managerImport
        title: "Import verified setup download"
        fileMode: Dialogs.FileDialog.OpenFile
        nameFilters: ["Windows applications (*.exe)"]
        onAccepted: {
            const error = wizard.backend.importPhantomManager(selectedFile)
            wizard.linkMessage = error || "Phantom Manager is ready. Select Open setup."
            wizard.showManagerRetry = error.length > 0
        }
    }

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
                visible: !wizard.atlasSetup
                text: "Phantom Maximum"
                color: Theme.ink
                font.pixelSize: 19
                font.weight: Font.DemiBold
            }
            Text {
                visible: !wizard.atlasSetup
                Layout.fillWidth: true
                text: "Turns on Game Mode, selects a performance power plan, and turns off background capture and transparency. It also removes any optional apps you selected in Tweaks."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            GlassButton {
                visible: !wizard.atlasSetup
                text: "Apply Phantom Playbook"
                primary: true
                enabled: wizard.canApplyProfile
                onClicked: {
                    wizard.applyRequested()
                    wizard.close()
                }
            }

            Text {
                visible: !wizard.atlasSetup && !wizard.canApplyProfile
                Layout.fillWidth: true
                text: wizard.profileUnavailableReason
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            Text {
                visible: wizard.atlasSetup
                text: wizard.setupAvailable ? "Atlas OS setup" : "Windows edition check"
                color: Theme.ink
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
            Text {
                visible: wizard.atlasSetup
                Layout.fillWidth: true
                text: wizard.setupAvailable
                    ? "The official Atlas setup handles Windows compatibility and asks whether to keep Microsoft Defender. Review its setup choices before confirming."
                    : wizard.compatibilityMessage
                color: Theme.muted
                wrapMode: Text.WordWrap
            }

            Text {
                visible: !wizard.atlasSetup || wizard.setupAvailable
                Layout.topMargin: 8
                text: "Desktop wallpaper"
                color: Theme.ink
                font.pixelSize: 19
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                visible: !wizard.atlasSetup || wizard.setupAvailable
                text: wizard.atlasSetup
                    ? "After setup, return to Phantom to use its wallpaper or restore your saved image in Windows Personalization."
                    : "Your wallpaper stays as it is by default. You can switch to Phantom or save a copy of the current image."
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            Image {
                visible: !wizard.atlasSetup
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
                    visible: !wizard.atlasSetup
                    text: "Use Phantom wallpaper"
                    enabled: wizard.backend.windows
                    onClicked: wizard.wallpaperMessage = wizard.backend.applyPhantomWallpaper()
                }
                GlassButton {
                    text: "Save current wallpaper"
                    visible: !wizard.atlasSetup || wizard.setupAvailable
                    enabled: wizard.backend.windows
                    onClicked: wallpaperBackup.open()
                }
                GlassButton {
                    visible: !wizard.atlasSetup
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
                visible: wizard.atlasSetup && text.length > 0
                text: wizard.linkMessage
                color: Theme.rose
                wrapMode: Text.WordWrap
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                GlassButton {
                    visible: wizard.setupAvailable
                    text: "Open setup"
                    primary: true
                    enabled: wizard.backend.windows && !wizard.backend.managerDownloading
                    onClicked: {
                        const error = wizard.backend.openPhantomManager()
                        if (error.length === 0) {
                            wizard.close()
                        } else {
                            wizard.linkMessage = error
                            wizard.showManagerRetry = true
                        }
                    }
                }
                GlassButton {
                    visible: wizard.setupAvailable && wizard.showManagerRetry
                    text: wizard.backend.managerDownloading ? "Downloading…" : "Retry download"
                    enabled: !wizard.backend.managerDownloading
                    onClicked: {
                        wizard.linkMessage = ""
                        wizard.backend.startPhantomManagerDownload()
                    }
                }
                GlassButton {
                    visible: wizard.setupAvailable && wizard.showManagerRetry && !wizard.backend.managerDownloading
                    text: "Download in browser"
                    onClicked: {
                        if (!wizard.backend.openPhantomManagerDownload())
                            wizard.linkMessage = "Could not open the official download in your browser."
                    }
                }
                GlassButton {
                    visible: wizard.setupAvailable && wizard.showManagerRetry && !wizard.backend.managerDownloading
                    text: "Use downloaded file"
                    onClicked: managerImport.open()
                }
                GlassButton {
                    visible: wizard.atlasSetup && !wizard.setupAvailable && wizard.backend.windows
                    text: "Windows Activation settings"
                    primary: true
                    onClicked: {
                        if (!wizard.backend.openWindowsActivation())
                            wizard.linkMessage = "Open Settings → System → Activation to check your edition."
                    }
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
