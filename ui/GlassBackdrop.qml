import QtQuick

Item {
    id: backdrop
    readonly property real cursorX: pointer.hovered && width > 0 && Theme.motion
                                    ? 2 * pointer.point.position.x / width - 1 : 0
    readonly property real cursorY: pointer.hovered && height > 0 && Theme.motion
                                    ? 2 * pointer.point.position.y / height - 1 : 0
    clip: true
    HoverHandler { id: pointer }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.bg0 }
            GradientStop { position: 1; color: Theme.bg1 }
        }
    }

    Repeater {
        model: [
            { x: 0.02, y: -0.4, size: 0.88, strength: 0.23, tone: "reflection", depth: 55 },
            { x: 0.65, y: 0.10, size: 0.76, strength: 0.19, tone: "haze", depth: -40 },
            { x: 0.32, y: 0.61, size: 0.72, strength: 0.15, tone: "reflection", depth: 35 }
        ]
        Glow {
            required property var modelData
            x: backdrop.width * modelData.x + backdrop.cursorX * modelData.depth
            y: backdrop.height * modelData.y + backdrop.cursorY * modelData.depth
            width: backdrop.width * modelData.size
            height: width
            color: Theme[modelData.tone]
            strength: modelData.strength
            Behavior on x { NumberAnimation { duration: Theme.ms(225); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.ms(225); easing.type: Easing.OutCubic } }
        }
    }
}
