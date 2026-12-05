import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

/**
 * Bar pill with an eject icon, shown while external drives are connected.
 * Filled icon: something is mounted. Click: the drives popup.
 */
RippleButton {
    id: root
    property bool popupOpen: false

    implicitWidth: row.implicitWidth + 20
    implicitHeight: Appearance.sizes.baseBarHeight - 8
    buttonRadius: Appearance.shape.full
    colBackground: Config.options?.bar.borderless ? ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1) : Appearance.colors.colSurfaceContainerHigh
    colBackgroundHover: Appearance.colors.colSurfaceContainerHighest
    colRipple: Appearance.colors.colSurfaceContainerHighestActive
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    colRippleToggled: Appearance.colors.colSecondaryContainerActive
    toggled: popupOpen
    readonly property color colContent: toggled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer0

    onClicked: root.popupOpen = !root.popupOpen

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        MaterialLoadingIndicator {
            visible: Drives.busy
            implicitSize: 22
            loading: visible
        }
        MaterialSymbol {
            visible: !Drives.busy
            text: "eject"
            fill: Drives.anyMounted ? 1 : 0
            iconSize: Appearance.font.pixelSize.larger
            color: root.colContent
        }
        StyledText {
            visible: Drives.count > 1
            text: Drives.count
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: Font.Medium
            color: root.colContent
        }
    }

    PopupToolTip {
        extraVisibleCondition: root.hovered && !root.popupOpen
        anchorEdges: (!Config.options.bar.bottom && !Config.options.bar.vertical) ? Edges.Bottom : Edges.Top
        text: {
            if (Drives.count === 1) return Translation.tr("%1 · click to eject").arg(Drives.drives[0].title);
            return Translation.tr("%1 external drives · click to eject").arg(Drives.count);
        }
    }

    Loader {
        active: root.popupOpen
        sourceComponent: DrivesPopup {
            anchor {
                window: root.QsWindow.window
                item: root
                gravity: Config.options.bar.vertical
                    ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                    : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                edges: Config.options.bar.vertical
                    ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                    : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
            }
            onCloseRequested: root.popupOpen = false
        }
    }
}
