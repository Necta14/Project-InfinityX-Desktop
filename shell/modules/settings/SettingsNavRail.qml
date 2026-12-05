import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Settings categories in the Android 16/17 style: each category has a fixed-hue
 * badge (BadgePalette) and categories are grouped under section titles.
 * Expanded (280px) it is a scrollable list with a full-width pill selection;
 * collapsed (96px) it is an expressive navigation rail with labels under the badges.
 */
Item {
    id: root
    property var pages: []
    property int currentIndex: 0
    property bool expanded: true
    signal selected(int index)

    implicitWidth: expanded ? 280 : 96
    Behavior on implicitWidth {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }

    StyledFlickable {
        id: flickable
        anchors.fill: parent
        clip: true
        contentHeight: column.implicitHeight + 16

        ColumnLayout {
            id: column
            width: flickable.width
            spacing: 2

            Repeater {
                model: root.pages
                delegate: ColumnLayout {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool selected: root.currentIndex === index
                    readonly property string hue: modelData.badgeHue ?? "grey"
                    readonly property bool startsSection: index === 0 || (root.pages[index - 1]?.section ?? "") !== (modelData.section ?? "")
                    Layout.fillWidth: true
                    spacing: 2

                    // Section title (expanded) or a short divider (collapsed)
                    StyledText {
                        visible: entry.startsSection && root.expanded && (entry.modelData.section ?? "").length > 0
                        Layout.leftMargin: 16
                        Layout.topMargin: entry.index === 0 ? 4 : 14
                        Layout.bottomMargin: 4
                        text: entry.modelData.section ?? ""
                        font.pixelSize: Appearance.typescale.labelLarge.size
                        font.weight: Font.Medium
                        color: Appearance.colors.colPrimary
                    }
                    Rectangle {
                        visible: entry.startsSection && !root.expanded && entry.index > 0
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        implicitWidth: 32
                        implicitHeight: 1
                        color: Appearance.colors.colOutlineVariant
                    }

                    RippleButton {
                        id: item
                        Layout.fillWidth: true
                        implicitHeight: root.expanded ? 52 : 72
                        buttonRadius: root.expanded ? height / 2 : Appearance.shape.large
                        toggled: entry.selected
                        colBackgroundToggled: Appearance.colors.colSecondaryContainer
                        colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                        colRippleToggled: Appearance.colors.colSecondaryContainerActive
                        onClicked: root.selected(entry.index)

                        contentItem: Item {
                            GridLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: root.expanded ? 8 : 0
                                    rightMargin: root.expanded ? 16 : 0
                                }
                                columns: root.expanded ? 2 : 1
                                rowSpacing: 4
                                columnSpacing: 14

                                Rectangle {
                                    Layout.alignment: root.expanded ? (Qt.AlignVCenter | Qt.AlignLeft) : Qt.AlignHCenter
                                    implicitWidth: 36
                                    implicitHeight: 36
                                    radius: Appearance.shape.full
                                    color: (Config.options.appearance.settingsBadges ?? true) ? BadgePalette.circle(entry.hue) : "transparent"
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: entry.modelData.icon
                                        rotation: entry.modelData.iconRotation ?? 0
                                        iconSize: 20
                                        fill: 1
                                        color: (Config.options.appearance.settingsBadges ?? true) ? BadgePalette.icon(entry.hue)
                                            : entry.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
                                    }
                                }
                                StyledText {
                                    Layout.fillWidth: root.expanded
                                    Layout.alignment: root.expanded ? Qt.AlignVCenter : Qt.AlignHCenter
                                    horizontalAlignment: root.expanded ? Text.AlignLeft : Text.AlignHCenter
                                    text: entry.modelData.name
                                    elide: Text.ElideRight
                                    font.pixelSize: root.expanded ? Appearance.typescale.bodyLarge.size : Appearance.typescale.labelMedium.size
                                    font.weight: entry.selected ? Font.DemiBold : Font.Medium
                                    color: entry.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurface
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
