import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A row of Material 3 filter chips (single choice), as on Android list screens (All apps filter).
 * options: [{ label, value, icon (optional) }]
 */
Flow {
    id: root
    readonly property bool drawsOwnSegment: true
    property var options: []
    property var current
    signal selected(var value)

    Layout.fillWidth: true
    spacing: 8

    Repeater {
        model: root.options
        delegate: RippleButton {
            id: chip
            required property var modelData
            readonly property bool active: root.current === modelData.value
            implicitHeight: 36
            implicitWidth: chipRow.implicitWidth + 28
            buttonRadius: Appearance.shape.small
            toggled: active
            colBackground: "transparent"
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            colRippleToggled: Appearance.colors.colSecondaryContainerActive
            onClicked: root.selected(modelData.value)

            Rectangle { // outline of an unselected chip
                anchors.fill: parent
                visible: !chip.active
                radius: chip.buttonRadius
                color: "transparent"
                border.width: 1
                border.color: Appearance.colors.colOutlineVariant
            }
            contentItem: Item {
                RowLayout {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        visible: chip.active || (chip.modelData.icon ?? "").length > 0
                        text: chip.active ? "check" : (chip.modelData.icon ?? "")
                        iconSize: 18
                        color: chip.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
                    }
                    StyledText {
                        text: chip.modelData.label
                        font.pixelSize: Appearance.typescale.labelLarge.size
                        color: chip.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
                    }
                }
            }
        }
    }
}
