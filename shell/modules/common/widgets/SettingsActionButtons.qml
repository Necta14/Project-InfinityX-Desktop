import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's ActionButtonsPreference (app info: Open / Uninstall / Force stop): a row of
 * equally wide tonal pill buttons, each with its label underneath.
 * actions: [{ icon, label, enabled (default true), danger (default false), run: () => {} }]
 */
RowLayout {
    id: root
    readonly property bool drawsOwnSegment: true
    property var actions: []

    Layout.fillWidth: true
    spacing: 8

    Repeater {
        model: root.actions
        delegate: ColumnLayout {
            id: action
            required property var modelData
            readonly property bool usable: modelData.enabled ?? true
            readonly property bool danger: modelData.danger ?? false
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 6
            opacity: usable ? 1 : 0.4

            RippleButton {
                Layout.fillWidth: true
                implicitHeight: 56
                enabled: action.usable
                buttonRadius: down ? Appearance.shape.large : Appearance.shape.full
                // All buttons are tonal, as on the phone; a destructive one only tints its glyph
                colBackground: Appearance.colors.colSecondaryContainer
                colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                colRipple: Appearance.colors.colSecondaryContainerActive
                onClicked: action.modelData.run()
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    text: action.modelData.icon
                    iconSize: 24
                    color: action.danger ? Appearance.colors.colError : Appearance.colors.colOnSecondaryContainer
                }
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: action.modelData.label
                elide: Text.ElideRight
                font.pixelSize: Appearance.typescale.labelLarge.size
                color: Appearance.colors.colOnSurface
            }
        }
    }
}
