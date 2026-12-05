import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets

/**
 * A standalone segmented list item (Compose SegmentedListItem / Android 16 SettingsLib):
 * 28px outer corners on the first/last item of a group, 4px inner corners, morphing to 32px
 * while pressed. Convenience layout: badge icon + title + optional subtitle + trailing content.
 * Inside a ContentSection it draws its own segment (drawsOwnSegment).
 */
Item {
    id: root
    readonly property bool drawsOwnSegment: true
    property bool segmentFirst: true
    property bool segmentLast: true
    property bool autoSegment: true // Inside a ContentSection, first/last follow the row's position
    property bool interactive: true
    property string icon: ""
    property string appIconName: "" // App icon (icon theme name) shown instead of the symbol badge
    property string badgeHue: "" // BadgePalette hue; empty = tonal secondaryContainer badge
    property string badgeKey: "" // or the key of a home category: its colour
    readonly property bool coloured: badgeHue.length > 0 || badgeKey.length > 0
    property string title: ""
    property string subtitle: ""
    property color colFill: Appearance.colors.colSettingsCard
    property color colFillHover: Appearance.colors.colSettingsCardHover
    property color colFillActive: Appearance.colors.colSettingsCardActive
    property bool highlighted: false
    default property alias trailingData: trailing.data
    readonly property alias hovered: mouseArea.containsMouse
    readonly property alias down: mouseArea.pressed

    signal clicked()

    readonly property real outerRadius: Appearance.shape.extraLarge
    readonly property real innerRadius: Appearance.shape.extraSmall
    readonly property real pressedRadius: Appearance.shape.extraLargeIncreased

    Layout.fillWidth: true
    implicitWidth: row.implicitWidth + 32
    implicitHeight: Math.max(root.subtitle.length > 0 ? Appearance.sizes.settingsRowTwoLine : Appearance.sizes.settingsRowMin, row.implicitHeight + 16)

    Rectangle {
        id: background
        anchors.fill: parent
        topLeftRadius: root.down ? root.pressedRadius : root.segmentFirst ? root.outerRadius : root.innerRadius
        topRightRadius: root.down ? root.pressedRadius : root.segmentFirst ? root.outerRadius : root.innerRadius
        bottomLeftRadius: root.down ? root.pressedRadius : root.segmentLast ? root.outerRadius : root.innerRadius
        bottomRightRadius: root.down ? root.pressedRadius : root.segmentLast ? root.outerRadius : root.innerRadius
        color: root.highlighted ? Appearance.colors.colPrimaryContainer
            : (root.down ? root.colFillActive : (root.hovered && root.interactive) ? root.colFillHover : root.colFill)

        Behavior on color {
            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
        }
        Behavior on topLeftRadius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on topRightRadius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on bottomLeftRadius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on bottomRightRadius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }

    RowLayout {
        id: row
        anchors {
            fill: parent
            leftMargin: 20
            rightMargin: 20
        }
        spacing: 16

        IconImage {
            visible: root.appIconName.length > 0
            Layout.alignment: Qt.AlignVCenter
            implicitSize: 40
            source: visible ? Quickshell.iconPath(root.appIconName, "application-x-executable") : ""
        }

        SettingsRowIcon {
            icon: root.appIconName.length > 0 ? "" : root.icon
            badged: root.coloured // Android subpages: plain icons; colour circles only for categories
            containerColor: root.badgeKey.length > 0 ? BadgePalette.solidOf(BadgePalette.pastel(root.badgeKey))
                : root.badgeHue.length > 0 ? BadgePalette.circle(root.badgeHue) : Appearance.colors.colSecondaryContainer
            iconColor: root.coloured ? "#FFFFFF" : Appearance.colors.colOnSecondaryContainer
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            visible: root.title.length > 0
            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: root.highlighted ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurface
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.subtitle.length > 0
                text: root.subtitle
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: root.highlighted ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurfaceVariant
                elide: Text.ElideRight
            }
        }

        RowLayout {
            id: trailing
            Layout.fillWidth: root.title.length === 0
            spacing: 8
        }
    }
}
