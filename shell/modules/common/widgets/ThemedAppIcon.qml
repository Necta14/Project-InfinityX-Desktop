import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects as GE
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android-style themed app icon: a monochrome glyph tinted with the Material You palette
 * on a uniform circle (or cookie squircle) container.
 * - Apps that ship a "-symbolic" icon get a clean single-color glyph.
 * - Other icons get a grayscale + colorize (duotone) fallback that keeps their details.
 * With appearance.themedIcons.enable off it is just the normal icon, with no effect layers.
 */
Item {
    id: root
    property string iconName: "" // Icon theme name (resolved here)
    property string source: "" // Or an explicit image source (e.g. tray items)
    property real size: 32
    property bool themed: Config.options.appearance.themedIcons.enable
    property string shape: Config.options.appearance.themedIcons.shape
    property color containerColor: Appearance.colors.colPrimaryContainer
    property color glyphColor: Appearance.colors.colOnPrimaryContainer
    property real glyphScale: showContainer ? 0.6 : 1
    property bool showContainer: true // false = tinted glyph only (status/tray icons)

    readonly property string symbolicPath: (root.themed && root.iconName.length > 0) ? Quickshell.iconPath(`${root.iconName}-symbolic`, true) : ""
    readonly property string resolvedSource: root.source.length > 0 ? root.source
        : root.iconName.length > 0 ? Quickshell.iconPath(root.iconName, "image-missing") : ""

    implicitWidth: size
    implicitHeight: size

    // Plain icon (themed icons off)
    IconImage {
        anchors.fill: parent
        visible: !root.themed
        source: root.themed ? "" : root.resolvedSource
        implicitSize: root.size
    }

    Loader {
        anchors.fill: parent
        active: root.themed
        sourceComponent: Item {
            // Container
            Rectangle {
                anchors.fill: parent
                visible: root.showContainer && root.shape !== "squircle"
                radius: width / 2
                color: root.containerColor
            }
            MaterialShape {
                anchors.fill: parent
                visible: root.showContainer && root.shape === "squircle"
                shape: MaterialShape.Shape.Cookie9Sided
                implicitSize: root.size
                color: root.containerColor
            }

            IconImage {
                id: glyphSource
                anchors.centerIn: parent
                width: root.size * root.glyphScale
                height: width
                implicitSize: width
                visible: false
                source: root.symbolicPath.length > 0 ? root.symbolicPath : root.resolvedSource
            }

            // Symbolic icon: flat tint
            GE.ColorOverlay {
                anchors.fill: glyphSource
                visible: root.symbolicPath.length > 0
                source: glyphSource
                color: root.glyphColor
            }

            // Full-color icon: grayscale + colorize fallback
            MultiEffect {
                anchors.fill: glyphSource
                visible: root.symbolicPath.length === 0
                source: glyphSource
                saturation: -1
                colorization: 1
                colorizationColor: root.glyphColor
                brightness: Appearance.m3colors.darkmode ? 0.15 : -0.1
                contrast: 0.15
            }
        }
    }
}
