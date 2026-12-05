import QtQuick

Item {
    id: orb
    property bool motion: Theme.motion
    property real pointerX: 0
    property real pointerY: 0

    SequentialAnimation on rotation {
        running: orb.motion && orb.visible
        loops: Animation.Infinite
        NumberAnimation { from: -4; to: 4; duration: 3400; easing.type: Easing.InOutSine }
        NumberAnimation { from: 4; to: -4; duration: 3400; easing.type: Easing.InOutSine }
    }

    Glow {
        anchors.centerIn: parent
        width: parent.width * 1.35
        height: width
        color: Theme.cyan
        strength: 0.2
    }

    Rectangle {
        width: parent.width * 0.9
        height: width * 0.44
        radius: width / 2
        anchors.centerIn: parent
        color: "transparent"
        border.color: "#456ea2"
        opacity: 0.5
        rotation: -22
        transform: Translate { x: orb.pointerX * -13; y: orb.pointerY * -10 }
    }

    Rectangle {
        width: parent.width * 0.96
        height: width * 0.54
        radius: width / 2
        anchors.centerIn: parent
        color: "transparent"
        border.color: "#314b79"
        opacity: 0.62
        rotation: 21
        transform: Translate { x: orb.pointerX * -22; y: orb.pointerY * -14 }
    }

    Image {
        id: ring
        anchors.fill: parent
        source: "assets/orb.png"
        fillMode: Image.PreserveAspectFit
        mipmap: true
        smooth: true
        transform: [
            Rotation {
                origin.x: ring.width / 2
                origin.y: ring.height / 2
                axis.x: 1; axis.y: 0; axis.z: 0
                angle: -orb.pointerY * 16
            },
            Rotation {
                origin.x: ring.width / 2
                origin.y: ring.height / 2
                axis.x: 0; axis.y: 1; axis.z: 0
                angle: orb.pointerX * 19
            },
            Translate { x: orb.pointerX * 22; y: orb.pointerY * 15 }
        ]
        SequentialAnimation on scale {
            running: orb.motion && orb.visible
            loops: Animation.Infinite
            NumberAnimation { from: 1; to: 1.045; duration: 2800; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.045; to: 1; duration: 2800; easing.type: Easing.InOutSine }
        }
    }
}
