import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Android 16/17 Quick Settings tile (AOSP qs/panels/ui/compose/infinitegrid).
 * - Expanded (size 2): icon + label + status. Compact (size 1): icon only.
 * - Off: pill on surfaceContainerHigh. On: 24px corners, primary fill.
 * - Two-part tiles (with a menu): the icon badge toggles, the body opens the menu.
 *   Enabled but idle -> primary squircle badge only; connected/in use -> full primary fill.
 */
GroupButton {
    id: root

    // Info to be passed to by repeater
    required property int buttonIndex
    required property var buttonData
    required property bool expandedSize
    required property real baseCellWidth
    required property real baseCellHeight
    required property real cellSpacing
    required property int cellSize

    // Signals
    signal openMenu()

    // Declared in specific toggles
    property QuickToggleModel toggleModel
    property string name: toggleModel?.name ?? ""
    property string statusText: (toggleModel?.hasStatusText) ? (toggleModel?.statusText || (toggled ? Translation.tr("On") : Translation.tr("Off"))) : ""
    property string tooltipText: toggleModel?.tooltipText ?? ""
    property string buttonIcon: toggleModel?.icon ?? "close"
    property bool available: toggleModel?.available ?? true
    toggled: toggleModel?.toggled ?? false
    property bool activeState: toggleModel?.activeState ?? toggled
    property var mainAction: toggleModel?.mainAction ?? null
    altAction: toggleModel?.hasMenu ? (() => root.openMenu()) : (toggleModel?.altAction ?? null)

    // Kept for the delegate chooser API; editing happens in QsEditor
    property bool editMode: false

    readonly property bool twoPart: root.expandedSize && (toggleModel?.hasMenu ?? false)
    // Full primary fill: single-target tiles when on, two-part tiles when connected / in use
    readonly property bool filled: root.toggled && (!root.twoPart || root.activeState)

    // Sizing
    baseWidth: root.baseCellWidth * cellSize + cellSpacing * (cellSize - 1)
    baseHeight: root.baseCellHeight
    // Android tiles keep their size; press feedback is a shape morph + a small spring scale
    bounce: false
    enableImplicitWidthAnimation: false
    enableImplicitHeightAnimation: false
    scale: root.down ? 0.96 : 1
    Behavior on scale {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
        }
    }
    Behavior on baseWidth {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    Behavior on baseHeight {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    opacity: 0
    Component.onCompleted: {
        opacity = 1
    }
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    enabled: available
    padding: 8
    horizontalPadding: padding
    verticalPadding: padding

    colBackground: Appearance.colors.colQsTileOff
    colBackgroundHover: Appearance.colors.colQsTileOffHover
    colBackgroundActive: Appearance.colors.colQsTileOffActive
    colBackgroundToggled: root.filled ? Appearance.colors.colQsTileOn : Appearance.colors.colQsTileOff
    colBackgroundToggledHover: root.filled ? Appearance.colors.colQsTileOnHover : Appearance.colors.colQsTileOffHover
    colBackgroundToggledActive: root.filled ? Appearance.colors.colQsTileOnActive : Appearance.colors.colQsTileOffActive
    // Tile shape from the settings: pill (dynamic: pill when off, 24px corners when on), rounded or square
    readonly property string tileShape: Config.options.sidebar.quickToggles.android.tileShape ?? "pill"
    buttonRadius: {
        if (tileShape === "rounded") return Appearance.shape.large;
        if (tileShape === "square") return Appearance.shape.small;
        return root.toggled ? Appearance.shape.extraLarge - 4 : height / 2;
    }
    buttonRadiusPressed: tileShape === "square" ? Appearance.shape.medium : tileShape === "rounded" ? Appearance.shape.largeIncreased : Appearance.shape.large
    property color colText: root.filled ? Appearance.colors.colOnQsTileOn : Appearance.colors.colOnQsTileOff
    property color colSubtext: root.filled ? ColorUtils.transparentize(Appearance.colors.colOnQsTileOn, 0.2) : Appearance.colors.colOnSurfaceVariant
    property color colIcon: (root.twoPart && root.toggled && !root.filled) ? Appearance.colors.colOnPrimary : colText

    // Unavailable tiles fade out (AOSP: 38% content)
    property real contentOpacity: root.available ? 1 : 0.38

    onClicked: {
        if (root.twoPart && root.altAction) root.altAction();
        else if (root.mainAction) root.mainAction();
    }

    contentItem: RowLayout {
        id: contentItem
        spacing: 8
        opacity: root.contentOpacity
        anchors {
            centerIn: root.expandedSize ? undefined : parent
            fill: root.expandedSize ? parent : undefined
            leftMargin: root.horizontalPadding
            rightMargin: root.horizontalPadding + 4
        }

        // Icon (a separate toggle target on two-part tiles)
        MouseArea {
            id: iconMouseArea
            hoverEnabled: true
            acceptedButtons: root.twoPart ? Qt.LeftButton : Qt.NoButton
            // Compact tiles: icon centered in the pill
            Layout.alignment: root.expandedSize ? (Qt.AlignVCenter | Qt.AlignLeft) : Qt.AlignCenter
            Layout.fillWidth: !root.expandedSize
            Layout.fillHeight: root.expandedSize
            Layout.topMargin: root.expandedSize ? root.verticalPadding : 0
            Layout.bottomMargin: root.expandedSize ? root.verticalPadding : 0
            implicitHeight: root.expandedSize ? iconBackground.implicitHeight : 32
            implicitWidth: root.expandedSize ? implicitHeight : 32
            cursorShape: Qt.PointingHandCursor

            onClicked: if (root.mainAction) root.mainAction()

            Rectangle {
                id: iconBackground
                anchors.centerIn: parent
                width: root.expandedSize ? parent.width : 32
                height: root.expandedSize ? parent.height : 32
                implicitWidth: height
                implicitHeight: root.baseCellHeight - root.verticalPadding * 2
                // Pill when off, 16px squircle when on (AOSP icon shape)
                radius: {
                    if (root.tileShape === "rounded") return Appearance.shape.medium;
                    if (root.tileShape === "square") return Appearance.shape.small - 2;
                    return (root.twoPart && root.toggled) ? Appearance.shape.large : height / 2;
                }
                color: {
                    if (!root.twoPart) return "transparent";
                    if (root.filled) return "transparent";
                    return root.toggled ? Appearance.colors.colPrimary : Appearance.colors.colSurfaceContainerHighest;
                }

                Behavior on radius {
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    fill: root.toggled ? 1 : 0
                    iconSize: root.expandedSize ? 24 : 26
                    color: root.colIcon
                    text: root.buttonIcon
                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }
                }

                // State layer for the separate icon target
                Rectangle {
                    anchors.fill: parent
                    visible: root.twoPart
                    radius: iconBackground.radius
                    color: ColorUtils.transparentize(root.colIcon, iconMouseArea.containsPress ? 0.88 : iconMouseArea.containsMouse ? 0.94 : 1)
                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }
                }
            }
        }

        // Label + status for the expanded size
        Loader {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            visible: root.expandedSize
            active: visible
            sourceComponent: Column {
                spacing: 0

                StyledText {
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font.pixelSize: Appearance.typescale.titleSmall.size
                    font.weight: Font.Medium
                    color: root.colText
                    elide: Text.ElideRight
                    text: root.name
                }

                StyledText {
                    visible: root.statusText
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font.pixelSize: Appearance.typescale.bodySmall.size
                    color: root.colSubtext
                    elide: Text.ElideRight
                    text: root.statusText
                }
            }
        }
    }

    StyledToolTip {
        extraVisibleCondition: root.tooltipText !== ""
        text: root.tooltipText
    }
}
