import QtQuick

Item {
    id: graphic
    readonly property real tiltX: pointer.hovered && Theme.motion && width > 0
                                  ? (pointer.point.position.x / width - 0.5) * 2 : 0
    readonly property real tiltY: pointer.hovered && Theme.motion && height > 0
                                  ? (pointer.point.position.y / height - 0.5) * 2 : 0
    HoverHandler { id: pointer }
    Glow {
        anchors.centerIn: parent
        width: 250
        height: 240
        strength: 0.35
        color: Theme.haze
    }
    Repeater {
        model: 3
        Rectangle {
            required property int index
            width: 100 + index * 36
            height: width
            radius: 27 + index * 9
            x: (graphic.width - width) / 2 + (index - 1) * (15 + graphic.tiltX * 16)
            y: (graphic.height - height) / 2 + (index - 1) * (8 + graphic.tiltY * 17)
            z: 3 - index
            color: Theme.alpha(index === 0 ? Theme.cyan : Theme.violet, index === 0 ? 0.16 : 0.075)
            border.color: Theme.alpha(index === 0 ? Theme.cyan : Theme.blue, 0.64 - index * 0.12)
            border.width: 1
            Behavior on x { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
            transform: [
                Rotation {
                    origin.x: 50 + index * 18
                    origin.y: 50 + index * 18
                    axis.x: 1; axis.y: 0; axis.z: 0
                    angle: -24 + graphic.tiltY * (10 + index * 4)
                    Behavior on angle { NumberAnimation { duration: Theme.ms(200) } }
                },
                Rotation {
                    origin.x: 50 + index * 18
                    origin.y: 50 + index * 18
                    axis.x: 0; axis.y: 1; axis.z: 0
                    angle: 30 + graphic.tiltX * (12 + index * 5)
                    Behavior on angle { NumberAnimation { duration: Theme.ms(200) } }
                },
                Rotation {
                    origin.x: 50 + index * 18
                    origin.y: 50 + index * 18
                    angle: 22 + index * 12
                }
            ]
            ShaderEffect {
                anchors.fill: parent
                visible: parent.index === 0 && GraphicsInfo.api !== GraphicsInfo.Software
                property point drift: Qt.point(graphic.tiltX, graphic.tiltY)
                property color lightColor: Theme.reflection
                fragmentShader: "shaders/liquid-lens.frag.qsb"
            }
            Icon {
                visible: parent.index === 0
                anchors.centerIn: parent
                name: "power"
                color: Theme.cyan
                width: 37
                height: 37
            }
        }
    }
}
