import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.functions

/**
 * Optional user picture behind the Quick Settings panel (Infinity X "Header image").
 * Header mode: the picture covers the top `headerHeight` px, dimmed, and fades into the panel color.
 * Full panel mode: the picture covers the whole panel, blurred and darker.
 * The picture is cropped to "cover" and follows the panel's rounded corners. Place it as the
 * first child of the panel background; with no picture set it is invisible and takes no space.
 */
Item {
    id: root

    // Corner radius of the panel this sits in
    property real cornerRadius: 0
    // Height of the panel, for full panel mode
    property real panelHeight: 0
    // Stays inside the panel's 1px border
    property real inset: 1

    readonly property var settings: Config.options.sidebar.quickPanel.background
    readonly property string imagePath: settings.imagePath ?? ""
    readonly property bool wanted: settings.enable && imagePath.length > 0
    readonly property bool fullPanel: settings.fullPanel
    readonly property real headerHeight: Math.max(80, settings.headerHeight)
    readonly property real dimAmount: Math.max(0, Math.min(100, settings.dim)) / 100
    // True while a picture is actually shown (loaded)
    readonly property bool ready: wanted && picture.status === Image.Ready

    anchors {
        top: parent.top
        left: parent.left
        right: parent.right
        margins: inset
    }
    height: fullPanel ? panelHeight - inset * 2 : Math.min(panelHeight - inset * 2, headerHeight)
    visible: opacity > 0

    Image {
        id: picture
        anchors.fill: parent
        visible: false // drawn through the effect below
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        source: !root.wanted ? "" : (root.imagePath.startsWith("/") ? `file://${root.imagePath}` : root.imagePath)
        sourceSize.width: Math.max(1, Math.ceil(root.width * 2)) // Decode no larger than needed; height keeps the aspect
    }

    // Rounded-corner mask: as tall as the panel so only the top corners show in header mode
    Item {
        id: cornerMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            width: parent.width
            height: root.fullPanel ? parent.height : parent.height + root.cornerRadius * 2
            radius: root.cornerRadius
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: picture
        maskEnabled: true
        maskSource: cornerMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        blurEnabled: root.fullPanel
        blurMax: 48
        blur: root.fullPanel ? 0.8 : 0
        autoPaddingEnabled: false
    }

    // Darkening layer so the text on top stays readable
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.cornerRadius
        topRightRadius: root.cornerRadius
        bottomLeftRadius: root.fullPanel ? root.cornerRadius : 0
        bottomRightRadius: root.fullPanel ? root.cornerRadius : 0
        color: ColorUtils.transparentize(Appearance.m3colors.m3scrim, 1 - root.dimAmount)
    }

    // Header mode: the lower part fades into the panel color, like on Android
    Rectangle {
        visible: !root.fullPanel
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: parent.height * 0.7
        gradient: Gradient {
            GradientStop { position: 0; color: ColorUtils.transparentize(Appearance.colors.colLayer0, 1) }
            GradientStop { position: 1; color: Appearance.colors.colLayer0 }
        }
    }

    // Full panel mode: tint toward the panel color so the cards keep their contrast
    Rectangle {
        visible: root.fullPanel
        anchors.fill: parent
        radius: root.cornerRadius
        color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.55)
    }

    opacity: ready ? 1 : 0
    Behavior on opacity {
        animation: Appearance.animation.effectsSlow.numberAnimation.createObject(this)
    }
}
