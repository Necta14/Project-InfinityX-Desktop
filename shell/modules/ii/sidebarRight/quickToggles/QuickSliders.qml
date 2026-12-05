import qs
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

/**
 * Android 17 Quick Settings sliders: thick M3 Expressive sliders (40px track,
 * 4x52 capsule handle, icon at the track's end) with a squircle side button.
 * Brightness -> configurable side action (Night Light by default), volume -> mute.
 */
ColumnLayout {
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    property bool minimized: false // Only the primary (brightness) slider
    readonly property string brightnessSideAction: Config.options.sidebar.quickToggles.android.brightnessSideAction ?? "nightLight"

    spacing: 0 // Rows add their own top margin so collapsing animates smoothly

    NightLightToggle { id: nightLightModel }
    AntiFlashbangToggle { id: antiFlashbangModel }
    readonly property var brightnessSideModel: brightnessSideAction === "antiFlashbang" ? antiFlashbangModel
        : brightnessSideAction === "nightLight" ? nightLightModel : null

    SliderRow {
        Layout.fillWidth: true
        first: true
        shown: Config.options.sidebar.quickSliders.showBrightness ?? true
        slider: QuickSlider {
            materialSymbol: "brightness_6"
            value: root.brightnessMonitor?.brightness ?? 0
            onMoved: root.brightnessMonitor?.setBrightness(value)
        }
        sideVisible: root.brightnessSideModel !== null
        sideIcon: root.brightnessSideModel?.icon ?? ""
        sideToggled: root.brightnessSideModel?.toggled ?? false
        sideTooltip: root.brightnessSideModel?.name ?? ""
        onSideClicked: root.brightnessSideModel?.mainAction()
    }

    SliderRow {
        Layout.fillWidth: true
        shown: !root.minimized && (Config.options.sidebar.quickSliders.showVolume ?? true)
        slider: QuickSlider {
            materialSymbol: Audio.sink?.audio?.muted ? "volume_off" : "volume_up"
            value: Audio.sink?.audio?.volume ?? 0
            onMoved: {
                Audio.sink.audio.volume = value
            }
        }
        sideIcon: Audio.sink?.audio?.muted ? "volume_off" : "volume_up"
        sideToggled: Audio.sink?.audio?.muted ?? false
        sideTooltip: Translation.tr("Mute")
        onSideClicked: Audio.toggleMute()
    }

    SliderRow {
        Layout.fillWidth: true
        shown: !root.minimized && (Config.options.sidebar.quickSliders.showMic ?? false)
        slider: QuickSlider {
            materialSymbol: Audio.source?.audio?.muted ? "mic_off" : "mic"
            value: Audio.source?.audio?.volume ?? 0
            onMoved: {
                Audio.source.audio.volume = value
            }
        }
        sideIcon: Audio.source?.audio?.muted ? "mic_off" : "mic"
        sideToggled: Audio.source?.audio?.muted ?? false
        sideTooltip: Translation.tr("Mute microphone")
        onSideClicked: Audio.toggleMicMute()
    }

    component SliderRow: RowLayout {
        id: sliderRow
        property alias slider: sliderHolder.data
        property bool sideVisible: true
        property string sideIcon
        property bool sideToggled: false
        property string sideTooltip
        // Collapsible rows morph height/margin instead of popping in and out
        property bool shown: true
        property bool first: false
        signal sideClicked()
        spacing: 8
        Layout.topMargin: (shown && !first) ? 8 : 0
        Layout.preferredHeight: shown ? 52 : 0
        opacity: shown ? 1 : 0
        visible: Layout.preferredHeight > 0.5
        clip: true
        Behavior on Layout.topMargin {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
        Behavior on Layout.preferredHeight {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
        Behavior on opacity {
            animation: Appearance.animation.effectsSlow.numberAnimation.createObject(this)
        }

        Item {
            id: sliderHolder
            Layout.fillWidth: true
            implicitHeight: 52
            onChildrenChanged: if (children.length > 0) children[0].anchors.fill = sliderHolder
        }

        M3IconButton {
            visible: sliderRow.sideVisible
            size: Appearance.sizes.qsSideButtonSize
            shape: "square"
            buttonRadius: Appearance.shape.large
            variant: "standard"
            colBackground: Appearance.colors.colQsTileOff
            colBackgroundHover: Appearance.colors.colQsTileOffHover
            colRipple: Appearance.colors.colQsTileOffActive
            colIcon: toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnQsTileOff
            iconName: sliderRow.sideIcon
            iconSize: 24
            toggled: sliderRow.sideToggled
            onClicked: sliderRow.sideClicked()
            StyledToolTip {
                text: sliderRow.sideTooltip
            }
        }
    }

    component QuickSlider: StyledSlider {
        id: quickSlider
        required property string materialSymbol
        property string secondaryMaterialSymbol
        configuration: StyledSlider.Configuration.M
        handleHeight: 52
        trackColor: Appearance.colors.colQsTileOff
        dotColor: Appearance.colors.colOnSurfaceVariant
        stopIndicatorValues: []
        dividerValues: secondaryMaterialSymbol.length > 0 ? [secondaryIcon.iconLocation] : []
        insetIcon: materialSymbol
        insetIconPosition: "end"
        insetIconColorInactive: Appearance.colors.colOnQsTileOff

        MaterialSymbol {
            id: secondaryIcon
            visible: secondaryMaterialSymbol.length > 0
            property real iconLocation: 0.3
            property bool nearIcon: iconLocation - quickSlider.value <= 0.1 && iconLocation - quickSlider.value > (quickSlider.handleWidth + 8 - 14) / quickSlider.effectiveDraggingWidth
            anchors {
                verticalCenter: quickSlider.verticalCenter
                right: nearIcon ? quickSlider.handle.right : quickSlider.right
                rightMargin: nearIcon ? 14 : (1 - iconLocation) * quickSlider.effectiveDraggingWidth + quickSlider.rightPadding + 8
            }
            iconSize: 20
            color: quickSlider.value >= iconLocation - 0.1 ? Appearance.colors.colOnPrimary : Appearance.colors.colOnQsTileOff
            text: secondaryMaterialSymbol

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }
    }
}
