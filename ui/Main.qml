import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtCore

ApplicationWindow {
    id: window
    required property var backend
    property int page: 0
    property var cpuHist: []
    property var memHist: []
    property var diskHist: []
    readonly property bool signedIn: backend.user.length > 0
    readonly property var sections: [
        { label: "Overview", icon: "overview", caption: "Live system usage and performance controls" },
        { label: "Power plans", icon: "power", caption: "Switch Windows power plans and restore your previous plan" },
        { label: "Tweaks", icon: "tools", caption: "Apply Windows settings from Purvansh Optimizer" },
        { label: "Licence", icon: "key", caption: "Activate or manage your licence" },
        { label: "Debloat", icon: "disk", caption: "Remove optional Windows apps from your account" },
        { label: "Settings", icon: "settings", caption: "Personalize Purvansh Optimizer" }
    ]

    width: 1150
    height: 760
    minimumWidth: 980
    minimumHeight: 620
    visible: true
    color: Theme.bg0
    title: "Purvansh Optimizer"
    palette.window: Theme.bg0
    palette.windowText: Theme.ink
    palette.base: Theme.panelTop
    palette.alternateBase: Theme.bg1
    palette.text: Theme.ink
    palette.button: Theme.raised
    palette.buttonText: Theme.ink
    palette.highlight: Theme.action
    palette.highlightedText: Theme.onAction
    palette.mid: Theme.stroke

    Settings {
        id: appearance
        category: "appearance"
        property bool dark: true
        property bool motion: true
    }

    Binding { target: Theme; property: "motion"; value: appearance.motion }
    Binding { target: Theme; property: "dark"; value: appearance.dark }

    function goTo(target) {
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
            memHist = []
            diskHist = []
        }
    }

    Connections {
        target: window.backend
        function onMetricsChanged() {
            window.cpuHist = window.pushSample(window.cpuHist, window.backend.cpu)
            window.memHist = window.pushSample(window.memHist, window.backend.memory)
            window.diskHist = window.pushSample(window.diskHist, window.backend.disk)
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
            onAppearanceRequested: appearance.dark = !appearance.dark
        }
    }

    Component {
        id: dashboard
        RowLayout {
            spacing: 0

            Rectangle {
                Layout.preferredWidth: 207
                Layout.fillHeight: true
                color: Theme.bg1

                Rectangle { anchors.right: parent.right; height: parent.height; width: 1; color: Theme.stroke }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 5

                    Brand { Layout.topMargin: 7; Layout.leftMargin: 7; Layout.bottomMargin: 25 }

                    Repeater {
                        model: [0, 1, 2, 4, 3, 5]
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
                        width: scroller.availableWidth
                        sourceComponent: [overviewPage, powerPage, tuningPage, licensePage,
                                          debloatPage, settingsPage][window.page]
                        onLoaded: scroller.contentItem.contentY = 0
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
            memHistory: window.memHist
            diskHistory: window.diskHist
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
            dark: appearance.dark
            motion: appearance.motion
            onThemeRequested: enabled => appearance.dark = enabled
            onMotionRequested: enabled => appearance.motion = enabled
        }
    }
}
