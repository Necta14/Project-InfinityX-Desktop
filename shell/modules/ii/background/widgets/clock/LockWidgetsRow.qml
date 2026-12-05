import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * A discreet row of small widgets shown under the lock screen clock. Each one has its own switch
 * in Config.options.lock.widgets (all off by default): weather, battery, now playing and the
 * next task (or the long date when there is none). Only uses data the shell already has
 * (Weather, Battery, MprisController, Todo); no new services.
 * `demo` (settings preview) fills in sample values where the real data is missing.
 */
RowLayout {
    id: root

    property bool demo: false
    readonly property var cfg: Config.options.lock.widgets
    // Widgets shown even when switched off in the config, e.g. "weather,battery" (screenshots only)
    property string forceList: ""
    function wanted(name) {
        return (cfg?.[name] ?? false) || forceList.split(",").indexOf(name) >= 0;
    }

    // Weather
    readonly property bool weatherReady: typeof Weather.data?.temp === "string" && Weather.data.temp.length > 0
    readonly property string weatherText: weatherReady ? Weather.data.temp : (demo ? "12°C" : "--")
    readonly property string weatherIcon: (weatherReady ? Icons.getWeatherIcon(Weather.data.wCode) : null) ?? (demo ? "partly_cloudy_day" : "cloud")
    // Battery
    readonly property bool batteryShown: Battery.available || demo
    readonly property int batteryPercent: Battery.available ? Math.round(Battery.percentage * 100) : 78
    readonly property bool batteryCharging: Battery.available ? Battery.isCharging : false
    // Now playing
    readonly property bool hasPlayer: MprisController.activePlayer !== null && (MprisController.activePlayer?.trackTitle ?? "").length > 0
    readonly property string mediaText: hasPlayer
        ? `${MprisController.activePlayer.trackTitle}${MprisController.activePlayer.trackArtist ? " · " + MprisController.activePlayer.trackArtist : ""}`
        : Translation.tr("Song title · Artist")
    // Next task, otherwise the long date
    readonly property var nextTask: (Todo.list ?? []).find(t => !t.done)
    readonly property string longDate: Qt.locale().toString(DateTime.clock.date, Qt.locale().name.startsWith("en") ? "dddd, MMMM d" : "dddd, d MMMM")
    readonly property string agendaText: nextTask ? nextTask.content : longDate.charAt(0).toUpperCase() + longDate.slice(1)
    readonly property string agendaIcon: nextTask ? "task_alt" : "calendar_today"

    readonly property bool anyShown: (wanted("weather"))
        || (wanted("battery") && batteryShown)
        || (wanted("media") && (hasPlayer || demo))
        || wanted("agenda")

    spacing: 10
    visible: anyShown

    component Chip: Rectangle {
        id: chip
        property string icon: ""
        property string text: ""
        property color iconColor: Appearance.m3colors.m3primaryFixed
        property real maxTextWidth: 360
        implicitHeight: 44
        implicitWidth: chipRow.implicitWidth + 28
        radius: height / 2
        color: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHigh, 0.2)
        border.width: 1
        border.color: ColorUtils.transparentize(Appearance.m3colors.m3outline, 0.7)

        RowLayout {
            id: chipRow
            anchors.centerIn: parent
            spacing: 8
            MaterialSymbol {
                text: chip.icon
                fill: 1
                iconSize: 22
                color: chip.iconColor
            }
            StyledText {
                Layout.maximumWidth: chip.maxTextWidth
                text: chip.text
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.Medium
                color: Appearance.m3colors.m3onSurface
            }
        }
    }

    Chip {
        visible: root.wanted("weather")
        icon: root.weatherIcon
        text: root.weatherText
    }
    Chip {
        visible: root.wanted("battery") && root.batteryShown
        icon: root.batteryCharging ? "bolt" : "battery_android_full"
        iconColor: (Battery.available && Battery.isLow && !Battery.isCharging) ? Appearance.m3colors.m3error : Appearance.m3colors.m3primaryFixed
        text: `${root.batteryPercent}%`
    }
    Chip {
        visible: root.wanted("media") && (root.hasPlayer || root.demo)
        icon: "music_note"
        text: root.mediaText
    }
    Chip {
        visible: root.wanted("agenda")
        icon: root.agendaIcon
        text: root.agendaText
        maxTextWidth: 300
    }
}
