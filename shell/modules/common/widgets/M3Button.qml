import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Material 3 Expressive common button. See https://m3.material.io/components/buttons/specs
 * Sizes S 40 / M 56 (any size works), pill shape that squares off a little while pressed.
 * Variants: filled, tonal, outlined, text. `danger` switches to the error colors.
 */
RippleButton {
    id: root
    property string iconName: ""
    property string label: ""
    property real size: 40
    property string variant: "filled" // filled, tonal, outlined, text
    property bool danger: false

    readonly property real iconSize: size >= 56 ? 24 : 20
    readonly property real sidePadding: size >= 56 ? 24 : 16

    implicitHeight: size
    implicitWidth: contentRow.implicitWidth + sidePadding * 2
    padding: 0
    buttonRadius: size / 2
    buttonRadiusPressed: size >= 56 ? Appearance.shape.large : Appearance.shape.medium
    opacity: enabled ? 1 : 0.38

    colBackground: variant === "filled" ? (danger ? Appearance.colors.colError : Appearance.colors.colPrimary)
        : variant === "tonal" ? (danger ? Appearance.colors.colErrorContainer : Appearance.colors.colSecondaryContainer)
        : "transparent"
    colBackgroundHover: variant === "filled" ? (danger ? Appearance.colors.colErrorHover : Appearance.colors.colPrimaryHover)
        : variant === "tonal" ? (danger ? Appearance.colors.colErrorContainerHover : Appearance.colors.colSecondaryContainerHover)
        : Appearance.colors.colLayer1Hover
    colRipple: variant === "filled" ? (danger ? Appearance.colors.colErrorActive : Appearance.colors.colPrimaryActive)
        : variant === "tonal" ? (danger ? Appearance.colors.colErrorContainerActive : Appearance.colors.colSecondaryContainerActive)
        : Appearance.colors.colLayer1Active

    property color colContent: variant === "filled" ? (danger ? Appearance.colors.colOnError : Appearance.colors.colOnPrimary)
        : variant === "tonal" ? (danger ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnSecondaryContainer)
        : (danger ? Appearance.colors.colError : Appearance.colors.colPrimary)

    Behavior on buttonRadius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
    Behavior on opacity {
        animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
    }

    Rectangle {
        anchors.fill: parent
        visible: root.variant === "outlined"
        color: "transparent"
        radius: root.buttonEffectiveRadius
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
    }

    contentItem: Item {
        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: 8
            MaterialSymbol {
                visible: root.iconName.length > 0
                text: root.iconName
                iconSize: root.iconSize
                fill: 1
                color: root.colContent
            }
            StyledText {
                visible: root.label.length > 0
                text: root.label
                font.pixelSize: root.size >= 56 ? Appearance.typescale.titleMedium.size : Appearance.typescale.labelLarge.size
                font.weight: Font.Medium
                color: root.colContent
            }
        }
    }
}
