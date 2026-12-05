import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock

/**
 * Clock style picker, like Android's "Custom Clock Style": a large preview with the chosen style,
 * its name, arrows (or Left/Right keys) and a strip of thumbnails to move between styles, and an
 * Apply button. Nothing is written to the config until Apply.
 * `target` picks what it is for: "lock" (preview of the lock screen, writes styleLocked; opened
 * from the Lock screen page) or "desktop" (preview of the clock on the wallpaper in its real
 * text color, writes style; opened from the Background page). "back" returns to that page.
 * The pages LockClockStyleConfig and DesktopClockStyleConfig are this with a target.
 */
ContentPage {
    id: page
    forceWidth: true
    focus: true

    property string target: "lock" // "lock" or "desktop"
    readonly property bool desktop: target === "desktop"
    readonly property var styles: LockClockStyles.forTarget(target)
    // II_LOCKSTYLE_PICK=<style id> opens the picker on that style (headless screenshots)
    readonly property string currentId: desktop ? Config.options.background.widgets.clock.style : Config.options.background.widgets.clock.styleLocked
    function indexOfStyle(id) {
        const index = styles.findIndex(style => style.id === id);
        return Math.max(0, index);
    }
    property int previewIndex: indexOfStyle((Quickshell.env("II_LOCKSTYLE_PICK") ?? "") || currentId)
    readonly property var previewStyle: styles[previewIndex]
    readonly property bool isApplied: previewStyle.id === currentId
    readonly property int count: styles.length
    readonly property bool wallpaperIsVideo: /\.(mp4|webm|mkv|avi|mov)$/i.test(Config.options.background.wallpaperPath)
    readonly property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath

    function step(delta) {
        previewIndex = (previewIndex + delta + count) % count;
    }
    function apply() {
        if (desktop) Config.options.background.widgets.clock.style = previewStyle.id;
        else Config.options.background.widgets.clock.styleLocked = previewStyle.id;
    }

    // The wallpaper under the desktop clock, found once for the preview and the thumbnails
    WallpaperRegion {
        id: wallpaperRegion
        wallpaperPath: page.wallpaperPath
    }
    readonly property color desktopTextColor: ColorUtils.readableOn(Appearance.colors.colPrimary, wallpaperRegion.dominantColor)

    Component.onCompleted: forceActiveFocus()
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onReturnPressed: apply()
    Keys.onEnterPressed: apply()

    Loader {
        Layout.fillWidth: true
        sourceComponent: page.desktop ? desktopPreview : lockPreview

        // Mouse wheel over the preview flips through the styles
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (Math.abs(event.angleDelta.y) < 40) return;
                page.step(event.angleDelta.y < 0 ? 1 : -1);
            }
        }
    }
    Component {
        id: lockPreview
        LockScreenPreview {
            styleOverride: page.previewStyle.id
        }
    }
    Component {
        id: desktopPreview
        DesktopClockPreview {
            styleId: page.previewStyle.id
            region: wallpaperRegion
        }
    }

    // Name, description and the arrows
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        M3IconButton {
            iconName: "chevron_left"
            size: 48
            onClicked: page.step(-1)
            StyledToolTip { text: Translation.tr("Previous style") }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: page.previewStyle.name
                font.family: Appearance.font.family.title
                font.pixelSize: Appearance.typescale.headlineMedium.size
                color: Appearance.colors.colOnSurface
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: page.previewStyle.description
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: `${page.previewIndex + 1} / ${page.count}`
                font.pixelSize: Appearance.typescale.labelMedium.size
                color: Appearance.colors.colOutline
            }
        }
        M3IconButton {
            iconName: "chevron_right"
            size: 48
            onClicked: page.step(1)
            StyledToolTip { text: Translation.tr("Next style") }
        }
    }

    // Every style, as the phone's pickers show their options: a strip that snaps to the centre.
    // Scrolling it selects (the centred card is the one previewed); cards shrink and fade
    // with their distance from the centre.
    ListView {
        id: strip
        Layout.fillWidth: true
        implicitHeight: 124
        orientation: ListView.Horizontal
        spacing: 10
        clip: true
        model: page.styles
        snapMode: ListView.SnapToItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: width / 2 - 88
        preferredHighlightEnd: width / 2 + 88
        highlightMoveDuration: 300
        highlightFollowsCurrentItem: true
        property bool ready: false
        Component.onCompleted: {
            currentIndex = page.previewIndex;
            positionViewAtIndex(currentIndex, ListView.Center);
            ready = true;
        }
        onCurrentIndexChanged: if (ready && page.previewIndex !== currentIndex) page.previewIndex = currentIndex
        Connections {
            target: page
            function onPreviewIndexChanged() {
                if (strip.currentIndex !== page.previewIndex) strip.currentIndex = page.previewIndex;
            }
        }
        // A wheel notch moves one style (and does not scroll the page)
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const delta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y;
                if (Math.abs(delta) < 40) return;
                page.step(delta < 0 ? 1 : -1);
            }
        }

        delegate: Item {
            id: thumb
            required property var modelData
            required property int index
            readonly property bool selected: index === page.previewIndex
            width: 176
            height: strip.height
            readonly property real previewScale: 176 / 1920
            // 1 at the centre of the strip, falling off linearly to its edges
            readonly property real offCentre: Math.min(1, Math.abs(x + width / 2 - strip.contentX - strip.width / 2) / Math.max(1, strip.width / 2))
            scale: 1 - 0.3 * offCentre
            opacity: 1 - 0.2 * offCentre

            ClippingRectangle {
                id: thumbFrame
                width: parent.width
                height: 176 * 9 / 16
                y: (parent.height - height) / 2
                radius: Appearance.shape.large
                color: Appearance.m3colors.m3surfaceContainerHigh
                readonly property int outline: thumb.selected || thumb.modelData.id === page.currentId ? 3 : 0

                Image {
                    anchors.fill: parent
                    source: page.wallpaperPath
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    sourceSize.width: 300
                }
                // The lock screen's dimmed wallpaper (the desktop one is shown as it is)
                Rectangle {
                    visible: !page.desktop
                    anchors.fill: parent
                    color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.55)
                }
                Item {
                    width: 1920
                    height: 1080
                    // The desktop clock is small: its thumbnail zooms in on it
                    scale: thumb.previewScale * (page.desktop ? 2.2 : 1)
                    transformOrigin: Item.Center
                    x: (thumbFrame.width - width) / 2
                    y: (thumbFrame.height - height) / 2
                    ClockFace {
                        anchors.centerIn: parent
                        styleId: thumb.modelData.id
                        onLockScreen: !page.desktop
                        colText: page.desktop ? page.desktopTextColor : Appearance.m3colors.m3onSurface
                        backdrop: wallpaperRegion.dominantColor
                    }
                }

                // Accent outline on the centred card and on the style in use, drawn over the picture
                Rectangle {
                    anchors.fill: parent
                    radius: thumbFrame.radius
                    color: "transparent"
                    border.width: thumbFrame.outline
                    border.color: Appearance.colors.colPrimary
                }

                // Marks the style that is in use
                Rectangle {
                    visible: thumb.modelData.id === page.currentId
                    anchors {
                        right: parent.right
                        top: parent.top
                        margins: 6
                    }
                    width: 20
                    height: 20
                    radius: 10
                    color: Appearance.colors.colPrimary
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "check"
                        iconSize: 14
                        color: Appearance.colors.colOnPrimary
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: page.previewIndex = thumb.index
            }
        }
    }

    M3Button {
        Layout.alignment: Qt.AlignHCenter
        size: 56
        enabled: !page.isApplied
        iconName: page.isApplied ? "check" : ""
        label: page.isApplied ? Translation.tr("Applied") : Translation.tr("Apply")
        onClicked: page.apply()
    }
}
