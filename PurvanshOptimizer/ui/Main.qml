import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ApplicationWindow {
    id: window
    required property var backend
    property bool motion: true
    property int page: 0
    readonly property bool signedIn: backend.user.length > 0
    readonly property color ink: "#f0f6ff"
    readonly property color muted: "#b0c2de"
    readonly property color blue: "#90eaff"

    width: 1140
    height: 790
    minimumWidth: 880
    minimumHeight: 620
    visible: true
    color: "#0a1120"
    title: "Purvansh Optimizer"
    onSignedInChanged: page = 0

    background: Rectangle {
        gradient: Gradient {
            GradientStop { position: 0; color: "#182842" }
            GradientStop { position: 0.47; color: "#101a30" }
            GradientStop { position: 1; color: "#080f1e" }
        }
    }

    component Brand: RowLayout {
        spacing: 11
        GlassPanel {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: 12
            edge: "#5fb4d8"
            upper: "#24496c"
            lower: "#183049"
            Text {
                anchors.centerIn: parent
                text: "P"
                color: "#a4eeff"
                font.pixelSize: 23
                font.weight: Font.Bold
            }
        }
        Text {
            Layout.fillWidth: true
            text: "PURVANSH\nGAMING"
            color: window.ink
            font.pixelSize: 12
            font.weight: Font.Bold
            font.letterSpacing: 2
        }
    }

    component LabelText: Text {
        color: window.muted
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }

    component Field: TextField {
        id: field
        Layout.fillWidth: true
        implicitHeight: 48
        padding: 12
        color: window.ink
        placeholderTextColor: "#9aafcc"
        selectionColor: "#376b9a"
        selectedTextColor: "white"
        font.pixelSize: 15
        background: Rectangle {
            radius: 10
            color: "#101b2f"
            border.width: field.activeFocus ? 2 : 1
            border.color: field.activeFocus ? "#91e6ff" : "#49617f"
            Behavior on border.color { ColorAnimation { duration: window.motion ? 160 : 0 } }
        }
    }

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
            from: 0.25
            to: 1
            duration: 320
            easing.type: Easing.OutCubic
        }
    }

    Component {
        id: login
        Item {
            Brand { x: 36; y: 28 }
            GlassButton {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 28
                motion: window.motion
                text: window.motion ? "Motion on" : "Motion off"
                checkable: true
                checked: window.motion
                onClicked: window.motion = !window.motion
            }
            GlassPanel {
                id: loginCard
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 22
                width: Math.min(parent.width - 84, 940)
                height: Math.min(parent.height - 138, 515)
                radius: 27
                clip: true

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * 0.49
                    topLeftRadius: 27
                    bottomLeftRadius: 27
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#263c63" }
                        GradientStop { position: 0.53; color: "#162843" }
                        GradientStop { position: 1; color: "#102039" }
                    }
                    Orb {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -34
                        width: Math.min(parent.width - 20, 420)
                        height: width
                        motion: window.motion
                        pointerX: window.motion && loginHover.hovered
                                  ? loginHover.point.position.x / parent.width * 2 - 1 : 0
                        pointerY: window.motion && loginHover.hovered
                                  ? loginHover.point.position.y / parent.height * 2 - 1 : 0
                        Behavior on pointerX { NumberAnimation { duration: 140 } }
                        Behavior on pointerY { NumberAnimation { duration: 140 } }
                    }
                    HoverHandler { id: loginHover }
                    Column {
                        x: 26
                        width: parent.width - 52
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 30
                        spacing: 9
                        Text {
                            text: "PC Optimizer"
                            color: window.ink
                            font.pixelSize: 38
                            font.weight: Font.DemiBold
                        }
                        LabelText {
                            width: parent.width
                            text: "Live system metrics, Windows power plans and gaming settings."
                        }
                    }
                }

                Item {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: parent.width * 0.51
                    ColumnLayout {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 38
                        spacing: 12
                        Text {
                            Layout.fillWidth: true
                            text: window.backend.profileExists ? "Welcome back" : "Create your profile"
                            color: window.ink
                            font.pixelSize: 30
                            font.weight: Font.DemiBold
                        }
                        LabelText {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 8
                            text: window.backend.profileExists
                                  ? "Sign in with your local profile password."
                                  : "Your profile is stored on this PC."
                        }
                        LabelText {
                            text: "Display name"
                            visible: !window.backend.profileExists
                        }
                        Field {
                            id: nameField
                            visible: !window.backend.profileExists
                            enabled: !window.backend.authBusy
                            placeholderText: "Your name"
                            Accessible.name: "Display name"
                            maximumLength: 32
                            onAccepted: passwordField.forceActiveFocus()
                        }
                        LabelText { text: "Password" }
                        Field {
                            id: passwordField
                            enabled: !window.backend.authBusy
                            echoMode: TextInput.Password
                            maximumLength: 128
                            placeholderText: window.backend.profileExists ? "Enter password" : "At least 12 characters"
                            Accessible.name: "Password"
                            onAccepted: authButton.clicked()
                        }
                        GlassButton {
                            id: authButton
                            Layout.fillWidth: true
                            Layout.topMargin: 5
                            motion: window.motion
                            primary: true
                            enabled: !window.backend.authBusy
                            text: window.backend.authBusy ? "Please wait…"
                                  : (window.backend.profileExists ? "Sign in" : "Create profile")
                            onClicked: {
                                if (!enabled)
                                    return
                                window.backend.authenticate(nameField.text, passwordField.text)
                                if (window.backend.authBusy)
                                    passwordField.clear()
                            }
                        }
                        LabelText {
                            Layout.fillWidth: true
                            Layout.minimumHeight: 32
                            color: "#ffb6c8"
                            text: window.backend.authMessage
                            Accessible.role: Accessible.StaticText
                        }
                    }
                    Component.onCompleted: {
                        if (window.backend.profileExists) passwordField.forceActiveFocus()
                        else nameField.forceActiveFocus()
                    }
                }
            }
        }
    }

    Component {
        id: dashboard
        Item {
            RowLayout {
                anchors.fill: parent
                anchors.margins: 23
                spacing: 23

                GlassPanel {
                    Layout.preferredWidth: 196
                    Layout.fillHeight: true
                    upper: "#1e2b42"
                    lower: "#101a2e"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10
                        Brand { Layout.topMargin: 4; Layout.bottomMargin: 24; Layout.fillWidth: true }

                        Repeater {
                            model: ["Overview", "Power plans", "Windows tools"]
                            GlassButton {
                                required property string modelData
                                required property int index
                                text: modelData
                                Layout.fillWidth: true
                                primary: window.page === index
                                motion: window.motion
                                onClicked: {
                                    window.page = index
                                    if (index === 1)
                                        window.backend.refreshPower()
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                        LabelText {
                            Layout.fillWidth: true
                            Layout.leftMargin: 5
                            color: window.blue
                            font.weight: Font.DemiBold
                            text: window.backend.user
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            motion: window.motion
                            text: window.motion ? "Motion on" : "Motion off"
                            checkable: true
                            checked: window.motion
                            onClicked: window.motion = !window.motion
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            motion: window.motion
                            text: "Sign out"
                            onClicked: window.backend.signOut()
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        Layout.bottomMargin: 1
                        Text {
                            Layout.fillWidth: true
                            text: ["Overview", "Power plans", "Windows tools"][window.page]
                            color: window.ink
                            font.pixelSize: 27
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.maximumWidth: 245
                            text: window.backend.machine
                            color: window.muted
                            elide: Text.ElideRight
                            font.pixelSize: 12
                        }
                    }

                    ScrollView {
                        id: scroller
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        contentWidth: availableWidth
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded
                        rightPadding: 11
                        clip: true

                        Loader {
                            width: scroller.availableWidth
                            sourceComponent: [overviewPage, powerPage, toolsPage][window.page]
                            onLoaded: scroller.contentItem.contentY = 0
                        }
                    }
                    LabelText {
                        Layout.fillWidth: true
                        Layout.minimumHeight: 22
                        text: window.backend.status
                        color: window.blue
                    }
                }
            }
        }
    }

    Component {
        id: overviewPage
        ColumnLayout {
            spacing: 17
            GlassPanel {
                id: hero
                Layout.fillWidth: true
                Layout.preferredHeight: 269
                upper: "#2a4161"
                lower: "#11213b"
                clip: true

                Orb {
                    width: Math.min(351, parent.width * 0.56)
                    height: width
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: -8
                    motion: window.motion
                    pointerX: window.motion && heroHover.hovered
                              ? heroHover.point.position.x / hero.width * 2 - 1 : 0
                    pointerY: window.motion && heroHover.hovered
                              ? heroHover.point.position.y / hero.height * 2 - 1 : 0
                    Behavior on pointerX { NumberAnimation { duration: 150 } }
                    Behavior on pointerY { NumberAnimation { duration: 150 } }
                }
                HoverHandler { id: heroHover }

                Column {
                    x: 25
                    width: parent.width * 0.58 - 25
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 13
                    Text {
                        text: "SYSTEM PERFORMANCE"
                        color: window.blue
                        font.pixelSize: 11
                        font.letterSpacing: 2
                        font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width
                        text: "Your gaming PC"
                        color: window.ink
                        font.pixelSize: parent.width >= 370 ? 41 : 33
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                    LabelText {
                        width: parent.width
                        text: "Monitor resource use and choose a Windows power plan for your setup."
                    }
                    GlassButton {
                        width: 170
                        motion: window.motion
                        primary: true
                        text: "View power plans"
                        onClicked: {
                            window.page = 1
                            window.backend.refreshPower()
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                MetricCard {
                    motion: window.motion
                    title: "CPU load"
                    symbol: "⌁"
                    value: window.backend.cpu
                    detail: "Total processor usage"
                }
                MetricCard {
                    motion: window.motion
                    title: "Memory"
                    symbol: "▤"
                    accent: "#aab8ff"
                    value: window.backend.memory
                    detail: window.backend.memoryLabel
                }
                MetricCard {
                    motion: window.motion
                    title: "System drive"
                    symbol: "◫"
                    accent: "#83edcd"
                    value: window.backend.disk
                    detail: window.backend.diskLabel
                }
            }
            GlassPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 78
                radius: 15
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 12
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text { text: "Active power plan"; color: window.ink; font.pixelSize: 15; font.weight: Font.DemiBold }
                        LabelText {
                            Layout.fillWidth: true
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                            text: window.backend.activePlan || "Unavailable"
                        }
                    }
                    GlassButton {
                        motion: window.motion
                        text: "Manage"
                        onClicked: {
                            window.backend.refreshPower()
                            window.page = 1
                        }
                    }
                }
            }
        }
    }

    Component {
        id: powerPage
        ColumnLayout {
            spacing: 14
            LabelText {
                Layout.fillWidth: true
                text: window.backend.windows
                      ? "Choose from the power plans Windows provides. Higher performance plans can use more battery."
                      : "Power plan changes require Windows."
            }
            LabelText {
                Layout.fillWidth: true
                visible: window.backend.windows && window.backend.plans.length === 0
                text: "Windows did not return any power plans."
            }
            Repeater {
                model: window.backend.plans
                GlassPanel {
                    id: planCard
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    radius: 15
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        Text {
                            Layout.fillWidth: true
                            text: planCard.modelData.name
                            color: window.ink
                            font.pixelSize: 17
                            elide: Text.ElideRight
                        }
                        GlassButton {
                            motion: window.motion
                            enabled: planCard.modelData.id !== window.backend.activePlanId
                            text: enabled ? "Apply plan" : "Active"
                            onClicked: window.backend.applyPlan(planCard.modelData.id)
                        }
                    }
                }
            }
            LabelText {
                Layout.fillWidth: true
                visible: window.backend.windows
                text: "Active plan · " + (window.backend.activePlan || "Unavailable")
            }
            RowLayout {
                spacing: 10
                GlassButton {
                    motion: window.motion
                    visible: window.backend.windows
                    text: "Refresh"
                    onClicked: window.backend.refreshPower()
                }
                GlassButton {
                    motion: window.motion
                    visible: window.backend.windows
                    Layout.preferredWidth: 190
                    enabled: window.backend.canRestore
                    text: "Restore previous plan"
                    onClicked: window.backend.restorePlan()
                }
            }
        }
    }

    Component {
        id: toolsPage
        ColumnLayout {
            spacing: 14
            LabelText {
                Layout.fillWidth: true
                text: window.backend.windows ? "Manage these features directly in Windows Settings."
                                             : "These tools require Windows."
            }
            Repeater {
                model: [
                    { name: "Startup apps", key: "startup", detail: "Review which apps start when you sign in." },
                    { name: "Game Mode", key: "gaming", detail: "Review the Windows gaming settings for this PC." },
                    { name: "Storage cleanup", key: "storage", detail: "Review temporary files and storage usage before removing anything." }
                ]
                GlassPanel {
                    id: toolCard
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 94
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Text {
                                text: toolCard.modelData.name
                                color: window.ink
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                            }
                            LabelText { Layout.fillWidth: true; text: toolCard.modelData.detail }
                        }
                        GlassButton {
                            motion: window.motion
                            enabled: window.backend.windows
                            text: "Open settings"
                            onClicked: window.backend.openSettings(toolCard.modelData.key)
                        }
                    }
                }
            }
        }
    }
}
