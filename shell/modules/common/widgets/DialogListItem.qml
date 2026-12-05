import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick

RippleButton {
    id: root
    property bool active: false

    horizontalPadding: Appearance.rounding.large
    verticalPadding: 12

    clip: true
    pointingHandCursor: !active    
    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    implicitHeight: contentItem.implicitHeight + verticalPadding * 2
    Behavior on implicitHeight {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }

    // Active (connected) device rows use the tertiary container accent
    colBackground: active ? Appearance.colors.colTertiaryContainer : ColorUtils.transparentize(Appearance.colors.colLayer3)
    colBackgroundHover: active ? colBackground : Appearance.colors.colLayer3Hover
    colRipple: active ? Appearance.colors.colTertiaryContainerActive : Appearance.colors.colLayer3Active
    buttonRadius: active ? Appearance.shape.largeIncreased : Appearance.shape.extraSmall
}
