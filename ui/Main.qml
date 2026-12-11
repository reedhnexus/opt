import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtCore

ApplicationWindow {
    id: window
    required property var backend
    property int page: 0
    property var cpuHist: []
    property int tabDirection: 1
    readonly property bool signedIn: backend.user.length > 0
    readonly property var sections: [
        { label: "Dashboard", icon: "overview", caption: "System usage, game sessions and performance profiles" },
        { label: "Power plans", icon: "power", caption: "Switch Windows power plans and restore your previous plan" },
        { label: "Tweaks", icon: "tools", caption: "Apply Windows settings from Purvansh Optimizer" },
        { label: "Licence", icon: "key", caption: "Activate or manage your licence" },
        { label: "Debloat", icon: "disk", caption: "Review installed apps, storage and removal effects" },
        { label: "Settings", icon: "settings", caption: "Personalize Purvansh Optimizer" },
        { label: "Game Mode", icon: "game", caption: "Choose how Windows handles your gaming sessions" },
        { label: "Hardware", icon: "pulse", caption: "Track process and system usage while you play" }
    ]

    width: 1260
    height: 805
    minimumWidth: 980
    minimumHeight: 660
    visible: true
    color: Theme.bg0
    title: "Purvansh Optimizer"
    background: GlassBackdrop {}
    palette.window: Theme.bg0
    palette.windowText: Theme.ink
    palette.base: Theme.panelTop
    palette.alternateBase: Theme.bg1
    palette.text: Theme.ink
    palette.button: Theme.raised
    palette.buttonText: Theme.ink
    palette.highlight: Theme.action
    palette.highlightedText: Theme.actionText
    palette.mid: Theme.stroke

    Settings {
        id: appearance
        category: "appearance"
        property bool darkTheme: false
        property bool motion: true
    }

    Binding { target: Theme; property: "motion"; value: appearance.motion }
    Binding { target: Theme; property: "dark"; value: appearance.darkTheme }

    function goTo(target) {
        if (page === target)
            return
        const order = [0, 6, 7, 1, 2, 4, 3, 5]
        tabDirection = order.indexOf(target) >= order.indexOf(page) ? 1 : -1
        page = target
        if (target === 1)
            backend.refreshPower()
    }

    function pushSample(samples, value) {
        if (value < 0)
            return samples
        const next = samples.concat([value])
        return next.length > 32 ? next.slice(1) : next
    }

    onSignedInChanged: {
        if (!signedIn) {
            page = 0
            cpuHist = []
        }
    }

    Connections {
        target: window.backend
        function onMetricsChanged() {
            window.cpuHist = window.pushSample(window.cpuHist, window.backend.cpu)
        }
        function onStatusChanged() { toast.show(window.backend.status) }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: window.signedIn ? dashboard : login
    }

    Toast {
        id: toast
        z: 100
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
    }

    Component {
        id: login
        LoginScreen {
            backend: window.backend
            onAppearanceRequested: appearance.darkTheme = !appearance.darkTheme
        }
    }

    Component {
        id: dashboard
        RowLayout {
            spacing: 0

            Rectangle {
                Layout.preferredWidth: 207
                Layout.fillHeight: true
                color: Theme.alpha(Theme.bg1, 0.72)

                Rectangle { anchors.right: parent.right; height: parent.height; width: 1; color: Theme.stroke }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 5

                    Brand { Layout.topMargin: 7; Layout.leftMargin: 7; Layout.bottomMargin: 25 }

                    Repeater {
                        model: [0, 6, 7, 1, 2, 4, 3, 5]
                        NavButton {
                            required property int modelData
                            Layout.fillWidth: true
                            implicitHeight: 41
                            enabled: !window.backend.windowsBusy || window.page === modelData
                            text: window.sections[modelData].label
                            iconName: window.sections[modelData].icon
                            active: window.page === modelData
                            onClicked: window.goTo(modelData)
                        }
                    }

                    Item { Layout.fillHeight: true }
                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.stroke; Layout.bottomMargin: 10 }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 5
                        spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: Theme.raised
                            Text {
                                anchors.centerIn: parent
                                text: window.backend.user.charAt(0).toUpperCase()
                                color: Theme.cyan
                                font.weight: Font.DemiBold
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: window.backend.user
                                color: Theme.ink
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: window.backend.licensed ? window.backend.licenseTier + " · Active" : "Monitoring access"
                                color: window.backend.licensed ? Theme.mint : Theme.muted
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }
                    GlassButton {
                        Layout.fillWidth: true
                        Layout.topMargin: 9
                        implicitHeight: 36
                        quiet: true
                        iconName: "logout"
                        text: "Sign out"
                        enabled: !window.backend.windowsBusy
                        onClicked: window.backend.signOut()
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 23
                spacing: 19

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: window.sections[window.page].label
                            color: Theme.ink
                            font.pixelSize: 29
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: window.sections[window.page].caption
                            color: Theme.muted
                            elide: Text.ElideRight
                        }
                    }
                    GlassButton {
                        visible: window.page === 0
                        text: window.backend.licensed ? "Optimize power" : "Activate licence"
                        iconName: "power"
                        primary: true
                        onClicked: window.backend.licensed ? window.backend.optimizeNow() : window.goTo(3)
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.stroke }

                ScrollView {
                    id: scroller
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    rightPadding: 8
                    clip: true

                    Loader {
                        id: pageLoader
                        width: scroller.availableWidth
                        property real slide: 0
                        transform: Translate { x: pageLoader.slide }
                        sourceComponent: [overviewPage, powerPage, tuningPage, licensePage,
                                          debloatPage, settingsPage, gamePage, hardwarePage][window.page]
                        onLoaded: {
                            scroller.contentItem.contentY = 0
                            reveal.stop()
                            if (Theme.motion) {
                                opacity = 0
                                slide = window.tabDirection * 22
                                reveal.start()
                            } else {
                                opacity = 1
                                slide = 0
                            }
                        }
                        ParallelAnimation {
                            id: reveal
                            NumberAnimation { target: pageLoader; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pageLoader; property: "slide"; to: 0; duration: 280; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: overviewPage
        OverviewPage {
            backend: window.backend
            cpuHistory: window.cpuHist
            onNavigate: target => window.goTo(target)
        }
    }
    Component {
        id: powerPage
        PowerPage { backend: window.backend; onNavigate: target => window.goTo(target) }
    }
    Component {
        id: tuningPage
        ToolsPage { backend: window.backend; onNavigate: target => window.goTo(target) }
    }
    Component {
        id: licensePage
        LicensePage { backend: window.backend }
    }
    Component {
        id: debloatPage
        DebloatPage { backend: window.backend; onNavigate: target => window.goTo(target) }
    }
    Component {
        id: settingsPage
        SettingsPage {
            dark: appearance.darkTheme
            motion: appearance.motion
            onThemeRequested: enabled => appearance.darkTheme = enabled
            onMotionRequested: enabled => appearance.motion = enabled
        }
    }
    Component {
        id: gamePage
        GamePage { backend: window.backend; onNavigate: target => window.goTo(target) }
    }
    Component {
        id: hardwarePage
        HardwarePage { backend: window.backend }
    }
}
