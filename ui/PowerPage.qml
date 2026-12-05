import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property var backend
    signal navigate(int target)
    spacing: 14

    LockBanner {
        visible: !page.backend.licensed
        message: "Applying a power plan is an optimization. Activate a licence to unlock it."
        onActivate: page.navigate(3)
    }

    Text {
        Layout.fillWidth: true
        text: page.backend.windows
              ? "Choose from the power plans Windows provides. Higher performance plans can use more battery."
              : "Power plan changes require Windows."
        color: Theme.muted
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }
    Text {
        Layout.fillWidth: true
        visible: page.backend.windows && page.backend.plans.length === 0
        text: "Windows did not return any power plans."
        color: Theme.muted
        font.pixelSize: 14
    }

    Repeater {
        model: page.backend.plans
        GlassPanel {
            id: planCard
            required property var modelData
            readonly property bool current: modelData.id === page.backend.activePlanId
            Layout.fillWidth: true
            Layout.preferredHeight: 82
            radius: 18
            edge: current ? Theme.alpha(Theme.cyan, 0.6) : Theme.stroke
            upper: current ? "#1b3150" : Theme.panelTop

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 18
                spacing: 16
                Rectangle {
                    Layout.preferredWidth: 22; Layout.preferredHeight: 22
                    radius: 11
                    color: "transparent"
                    border.width: 2
                    border.color: planCard.current ? Theme.cyan : Theme.strokeHi
                    Rectangle {
                        anchors.centerIn: parent
                        width: 10; height: 10; radius: 5
                        color: Theme.cyan
                        visible: planCard.current
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: planCard.modelData.name
                    color: Theme.ink
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Chip { visible: planCard.current; text: "Active"; tone: Theme.cyan }
                GlassButton {
                    visible: !planCard.current
                    locked: !page.backend.licensed
                    text: "Apply plan"
                    onClicked: page.backend.licensed ? page.backend.applyPlan(planCard.modelData.id)
                                                     : page.navigate(3)
                }
            }
        }
    }

    RowLayout {
        visible: page.backend.windows
        spacing: 10
        Layout.topMargin: 4
        GlassButton { iconName: "refresh"; text: "Refresh"; onClicked: page.backend.refreshPower() }
        GlassButton {
            iconName: "undo"
            implicitWidth: 210
            enabled: page.backend.canRestore
            text: "Restore previous plan"
            onClicked: page.backend.restorePlan()
        }
    }
}
