import QtQuick

// Slowly drifting colour fields behind the whole app.
Item {
    id: aurora
    clip: true
    readonly property bool live: Theme.motion && visible

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#0c1426" }
            GradientStop { position: 1; color: Theme.bg0 }
        }
    }

    Glow {
        id: blueField
        width: 980; height: 980
        color: Theme.blue
        strength: 0.26
        x: -300; y: -420
        SequentialAnimation on x {
            running: aurora.live; loops: Animation.Infinite
            NumberAnimation { to: -120; duration: 16000; easing.type: Easing.InOutSine }
            NumberAnimation { to: -300; duration: 16000; easing.type: Easing.InOutSine }
        }
        SequentialAnimation on y {
            running: aurora.live; loops: Animation.Infinite
            NumberAnimation { to: -330; duration: 19000; easing.type: Easing.InOutSine }
            NumberAnimation { to: -420; duration: 19000; easing.type: Easing.InOutSine }
        }
    }
    Glow {
        id: violetField
        width: 860; height: 860
        color: Theme.violet
        strength: 0.2
        x: aurora.width - 520; y: aurora.height - 480
        SequentialAnimation on opacity {
            running: aurora.live; loops: Animation.Infinite
            NumberAnimation { to: 0.55; duration: 9000; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 9000; easing.type: Easing.InOutSine }
        }
    }
    Glow {
        width: 620; height: 620
        color: Theme.cyan
        strength: 0.11
        x: aurora.width * 0.52; y: -250
    }
}
