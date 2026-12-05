import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ApplicationWindow {
    id: window
    required property var backend
    property bool motion: true
    property int page: 0
    property var cpuHist: []
    property var memHist: []
    property var diskHist: []
    readonly property bool signedIn: backend.user.length > 0
    readonly property var pageTitles: ["Overview", "Power plans", "Windows tools", "Licence"]
    readonly property var pageSubtitles: [
        "Live health of your gaming PC",
        "Pick the Windows power plan that fits your session",
        "Jump straight to the settings that matter for gaming",
        "Activate and manage your Purvansh Optimizer licence"
    ]

    width: 1200
    height: 820
    minimumWidth: 1060
    minimumHeight: 700
    visible: true
    color: Theme.bg0
    title: "Purvansh Optimizer"

    Binding { target: Theme; property: "motion"; value: window.motion }

    function goTo(target) {
        page = target
        if (target === 1)
            backend.refreshPower()
    }
    function pushSample(list, value) {
        if (value < 0)
            return list
        var next = list.concat([value])
        return next.length > 40 ? next.slice(next.length - 40) : next
    }

    onSignedInChanged: {
        page = 0
        if (!signedIn) {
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

    background: Aurora {}

    Loader {
        id: screenLoader
        anchors.fill: parent
        sourceComponent: window.signedIn ? dashboard : login
        onLoaded: {
            if (window.motion)
                reveal.restart()
            else
                opacity = 1
        }
        NumberAnimation on opacity {
            id: reveal
            running: false
            from: 0
            to: 1
            duration: 380
            easing.type: Easing.OutCubic
        }
    }

    Toast {
        id: toast
        z: 100
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
    }

    Component {
        id: login
        LoginScreen {
            backend: window.backend
            onMotionRequested: function(enabled) { window.motion = enabled }
        }
    }

    Component {
        id: dashboard
        Item {
            RowLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 22

                // Sidebar
                GlassPanel {
                    Layout.preferredWidth: 236
                    Layout.fillHeight: true
                    radius: 24
                    upper: "#162139"
                    lower: "#0c1424"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 6

                        Brand { Layout.topMargin: 6; Layout.leftMargin: 4; Layout.bottomMargin: 22 }

                        Text {
                            text: "WORKSPACE"
                            color: Theme.dim
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            font.letterSpacing: 2
                            Layout.leftMargin: 8
                            Layout.bottomMargin: 4
                        }
                        Repeater {
                            model: [
                                { label: "Overview", icon: "overview" },
                                { label: "Power plans", icon: "power" },
                                { label: "Windows tools", icon: "tools" },
                                { label: "Licence", icon: "key" }
                            ]
                            NavButton {
                                id: navItem
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                text: modelData.label
                                iconName: modelData.icon
                                active: window.page === index
                                dot: index === 3 ? (window.backend.licensed ? Theme.mint : Theme.amber) : "transparent"
                                onClicked: window.goTo(index)
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Licence status tile
                        GlassPanel {
                            Layout.fillWidth: true
                            Layout.preferredHeight: window.backend.licensed ? 62 : 104
                            radius: 16
                            edge: Theme.alpha(window.backend.licensed ? Theme.mint : Theme.amber, 0.4)
                            upper: Theme.alpha(window.backend.licensed ? Theme.mint : Theme.amber, 0.1)
                            lower: Theme.alpha(window.backend.licensed ? Theme.mint : Theme.amber, 0.04)
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8
                                RowLayout {
                                    spacing: 9
                                    Icon {
                                        name: window.backend.licensed ? "shield" : "lock"
                                        color: window.backend.licensed ? Theme.mint : Theme.amber
                                        width: 18; height: 18
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: window.backend.licensed ? window.backend.licenseTier + " · Active" : "Unlicensed"
                                        color: Theme.ink
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                }
                                GlassButton {
                                    visible: !window.backend.licensed
                                    Layout.fillWidth: true
                                    implicitHeight: 36
                                    primary: true
                                    text: "Activate"
                                    onClicked: window.goTo(3)
                                }
                            }
                        }

                        // Animations toggle
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            Layout.rightMargin: 4
                            Layout.topMargin: 6
                            Text { text: "Animations"; color: Theme.muted; font.pixelSize: 13; Layout.fillWidth: true }
                            Toggle {
                                checked: window.motion
                                onToggled: window.motion = checked
                                Accessible.name: "Animations"
                            }
                        }

                        Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4; height: 1; color: Theme.stroke }

                        // User
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36
                                radius: 18
                                gradient: Gradient {
                                    GradientStop { position: 0; color: "#3a6fa8" }
                                    GradientStop { position: 1; color: "#7a6ae0" }
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: window.backend.user.length > 0 ? window.backend.user.charAt(0).toUpperCase() : ""
                                    color: "white"
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: window.backend.user
                                color: Theme.ink
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            implicitHeight: 40
                            quiet: true
                            iconName: "logout"
                            text: "Sign out"
                            onClicked: window.backend.signOut()
                        }
                    }
                }

                // Content
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 16
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Text {
                                text: window.pageTitles[window.page]
                                color: Theme.ink
                                font.pixelSize: 30
                                font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true
                                text: window.pageSubtitles[window.page]
                                color: Theme.muted
                                font.pixelSize: 14
                                elide: Text.ElideRight
                            }
                        }
                        Text {
                            Layout.maximumWidth: 220
                            text: window.backend.machine
                            color: Theme.dim
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                        Chip {
                            text: window.backend.licensed ? "Licensed · " + window.backend.licenseTier : "Unlicensed"
                            tone: window.backend.licensed ? Theme.mint : Theme.amber
                            interactive: true
                            onClicked: window.goTo(3)
                        }
                    }

                    ScrollView {
                        id: scroller
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: availableWidth
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded
                        rightPadding: 12
                        clip: true

                        Loader {
                            width: scroller.availableWidth
                            sourceComponent: [overviewPage, powerPage, toolsPage, licensePage][window.page]
                            onLoaded: scroller.contentItem.contentY = 0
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
            memHistory: window.memHist
            diskHistory: window.diskHist
            onNavigate: function(target) { window.goTo(target) }
        }
    }
    Component {
        id: powerPage
        PowerPage {
            backend: window.backend
            onNavigate: function(target) { window.goTo(target) }
        }
    }
    Component {
        id: toolsPage
        ToolsPage {
            backend: window.backend
            onNavigate: function(target) { window.goTo(target) }
        }
    }
    Component {
        id: licensePage
        LicensePage { backend: window.backend }
    }
}
