import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Square-ish tonal tile for a quick action; corners morph tighter while pressed (M3 Expressive)
RippleButton {
    id: root
    property string iconName
    property string label
    property bool emphasized: false

    Layout.fillWidth: true
    Layout.preferredWidth: 1 // equal columns in the grid
    implicitHeight: 76
    buttonRadius: 22
    buttonRadiusPressed: 12
    colBackground: emphasized ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
    colBackgroundHover: emphasized ? Appearance.colors.colPrimaryContainerHover : Appearance.colors.colSecondaryContainerHover
    colRipple: emphasized ? Appearance.colors.colPrimaryContainerActive : Appearance.colors.colSecondaryContainerActive
    readonly property color colContent: emphasized ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer

    Behavior on buttonEffectiveRadius {
        animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
    }

    contentItem: ColumnLayout {
        spacing: 4
        MaterialSymbol {
            Layout.alignment: Qt.AlignHCenter
            text: root.iconName
            iconSize: 24
            fill: root.down ? 1 : 0
            color: root.colContent
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: root.width - 12
            elide: Text.ElideRight
            text: root.label
            color: root.colContent
            font.pixelSize: Appearance.typescale.labelLarge.size
            font.weight: Appearance.typescale.labelLarge.weight
        }
    }
}
