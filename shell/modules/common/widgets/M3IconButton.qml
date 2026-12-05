import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * Material 3 Expressive icon button. See https://m3.material.io/components/icon-buttons/specs
 * Sizes XS 32 / S 40 / M 56 / L 96 / XL 136 (any size works); round or square shape,
 * with the pressed-state shape morph. Variants: standard, filled, tonal, outlined.
 */
RippleButton {
    id: root
    property string iconName: ""
    property real size: 40
    property real iconSize: size >= 136 ? 40 : size >= 96 ? 32 : size >= 56 ? 24 : 20
    property string shape: "round" // round, square
    property string variant: "tonal" // standard, filled, tonal, outlined
    property bool iconFill: root.toggled

    readonly property real squareRadius: size >= 96 ? Appearance.shape.extraLarge : size >= 56 ? Appearance.shape.large : Appearance.shape.medium
    readonly property real pressedRadius: size >= 96 ? Appearance.shape.large : size >= 56 ? Appearance.shape.medium : Appearance.shape.small

    implicitWidth: size
    implicitHeight: size
    padding: 0
    buttonRadius: shape === "square" ? squareRadius : size / 2
    buttonRadiusPressed: pressedRadius

    colBackground: variant === "filled" ? Appearance.colors.colPrimary
        : variant === "tonal" ? Appearance.colors.colSecondaryContainer
        : "transparent"
    colBackgroundHover: variant === "filled" ? Appearance.colors.colPrimaryHover
        : variant === "tonal" ? Appearance.colors.colSecondaryContainerHover
        : Appearance.colors.colLayer1Hover
    colRipple: variant === "filled" ? Appearance.colors.colPrimaryActive
        : variant === "tonal" ? Appearance.colors.colSecondaryContainerActive
        : Appearance.colors.colLayer1Active
    colBackgroundToggled: Appearance.colors.colPrimary
    colBackgroundToggledHover: Appearance.colors.colPrimaryHover
    colRippleToggled: Appearance.colors.colPrimaryActive

    property color colIcon: root.toggled ? Appearance.colors.colOnPrimary
        : variant === "filled" ? Appearance.colors.colOnPrimary
        : variant === "tonal" ? Appearance.colors.colOnSecondaryContainer
        : Appearance.colors.colOnSurfaceVariant

    Behavior on buttonRadius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    Rectangle {
        anchors.fill: parent
        visible: root.variant === "outlined" && !root.toggled
        color: "transparent"
        radius: root.buttonEffectiveRadius
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
    }

    contentItem: Item {
        MaterialSymbol {
            anchors.centerIn: parent
            text: root.iconName
            iconSize: root.iconSize
            fill: root.iconFill ? 1 : 0
            color: root.colIcon
        }
    }
}
