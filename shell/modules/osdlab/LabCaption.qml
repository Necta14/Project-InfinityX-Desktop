pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

// The lab's label: which style is playing and which case it is showing.
Item {
    id: root
    required property LabState osd
    property int number: 0
    property int total: 0
    property string name: ""
    property string description: ""
    property real progress: 0

    implicitWidth: 340
    implicitHeight: card.implicitHeight
    opacity: name !== "" ? 1 : 0
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    StyledRectangularShadow {
        target: card
    }
    Rectangle {
        id: card
        width: parent.width
        implicitHeight: col.implicitHeight + 32
        radius: Appearance.rounding.verylarge
        color: Appearance.colors.colSurfaceContainer
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant

        ColumnLayout {
            id: col
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 6

            RowLayout {
                spacing: 8
                Rectangle {
                    implicitWidth: labLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: Appearance.colors.colPrimaryContainer
                    StyledText {
                        id: labLabel
                        anchors.centerIn: parent
                        text: "OSD LAB"
                        color: Appearance.colors.colOnPrimaryContainer
                        font.pixelSize: Appearance.typescale.labelSmall.size
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }
                StyledText {
                    text: `Style ${root.number} of ${root.total}`
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelMedium.size
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: root.name
                color: Appearance.colors.colOnSurface
                font.family: Appearance.font.family.title
                font.pixelSize: Appearance.typescale.headlineSmall.size
                font.variableAxes: Appearance.font.variableAxes.title
            }
            StyledText {
                Layout.fillWidth: true
                text: root.description
                wrapMode: Text.WordWrap
                color: Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.typescale.bodySmall.size
            }

            RowLayout {
                Layout.topMargin: 4
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: root.osd.cases
                    Rectangle {
                        id: chip
                        required property string modelData
                        required property int index
                        readonly property bool current: root.osd.kind === modelData
                        Layout.fillWidth: true
                        implicitHeight: 28
                        radius: current ? 14 : 6
                        topLeftRadius: index === 0 ? 14 : radius
                        bottomLeftRadius: index === 0 ? 14 : radius
                        topRightRadius: index === 3 ? 14 : radius
                        bottomRightRadius: index === 3 ? 14 : radius
                        color: current ? Appearance.colors.colPrimary : Appearance.colors.colSurfaceContainerHighest
                        Behavior on color {
                            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                        }
                        Behavior on radius {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        StyledText {
                            anchors.centerIn: parent
                            text: chip.modelData === "dnd" ? "DND" : root.osd.caseLabels[chip.modelData]
                            color: chip.current ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSurfaceVariant
                            font.pixelSize: Appearance.typescale.labelMedium.size
                            font.weight: Font.Medium
                        }
                    }
                }
            }

            Rectangle {
                Layout.topMargin: 4
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Appearance.colors.colSecondaryContainer
                Rectangle {
                    height: parent.height
                    radius: 2
                    width: parent.width * root.progress
                    color: Appearance.colors.colPrimary
                }
            }
        }
    }
}
