import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Sound. II_AUDIO_FAKE=<path to a JSON sample> replaces PipeWire with local state that writes
 * nothing (headless screenshots): {mediaVolume, mediaMuted, micVolume, micMuted, outputs, output,
 * inputs, input, apps: [{name, volume}]}.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)

    readonly property string fakePath: Quickshell.env("II_AUDIO_FAKE") ?? ""
    readonly property bool fake: fakePath.length > 0
    property var sample: ({})
    property var sampleApps: []
    property real fakeMedia: 0
    property bool fakeMediaMuted: false
    property real fakeMic: 0
    property bool fakeMicMuted: false
    property int fakeOutput: 0
    property int fakeInput: 0
    property bool hasEasyEffects: false

    FileView {
        path: page.fake ? page.fakePath : ""
        blockLoading: true
        onLoaded: {
            const s = JSON.parse(text());
            page.sample = s;
            page.sampleApps = (s.apps ?? []).map(a => ({ name: a.name, volume: a.volume }));
            page.fakeMedia = s.mediaVolume ?? 0;
            page.fakeMediaMuted = s.mediaMuted ?? false;
            page.fakeMic = s.micVolume ?? 0;
            page.fakeMicMuted = s.micMuted ?? false;
            page.fakeOutput = s.output ?? 0;
            page.fakeInput = s.input ?? 0;
        }
    }

    Process {
        command: ["which", "easyeffects"]
        running: true
        onExited: code => page.hasEasyEffects = (code === 0)
    }

    // Keep the audio properties of every node live
    PwObjectTracker {
        objects: page.fake ? [] : [...Audio.outputDevices, ...Audio.inputDevices, ...Audio.outputAppNodes, ...Audio.inputAppNodes]
    }

    readonly property real mediaVolume: fake ? fakeMedia : (Audio.sink?.audio?.volume ?? 0)
    readonly property bool mediaMuted: fake ? fakeMediaMuted : (Audio.sink?.audio?.muted ?? false)
    readonly property real micVolume: fake ? fakeMic : (Audio.source?.audio?.volume ?? 0)
    readonly property bool micMuted: fake ? fakeMicMuted : (Audio.source?.audio?.muted ?? false)

    function setMedia(v: real) {
        if (fake) fakeMedia = v;
        else if (Audio.sink?.audio) Audio.sink.audio.volume = v;
    }
    function toggleMediaMute() {
        if (fake) fakeMediaMuted = !fakeMediaMuted;
        else if (Audio.sink?.audio) Audio.sink.audio.muted = !Audio.sink.audio.muted;
    }
    function setMic(v: real) {
        if (fake) fakeMic = v;
        else if (Audio.source?.audio) Audio.source.audio.volume = v;
    }
    function toggleMicMute() {
        if (fake) fakeMicMuted = !fakeMicMuted;
        else if (Audio.source?.audio) Audio.source.audio.muted = !Audio.source.audio.muted;
    }

    // Device lists as dialog options; the value is the node name (the index in the sample)
    function deviceOptions(sink: bool): var {
        if (fake) return (sample[sink ? "outputs" : "inputs"] ?? []).map((n, i) => ({ displayName: n, value: i }));
        return (sink ? Audio.outputDevices : Audio.inputDevices).map(n => ({ displayName: Audio.friendlyDeviceName(n), value: n.name }));
    }
    function pickDevice(sink: bool, value) {
        if (fake) {
            if (sink) fakeOutput = value; else fakeInput = value;
            return;
        }
        const list = sink ? Audio.outputDevices : Audio.inputDevices;
        const node = list.find(n => n.name === value);
        if (!node) return;
        if (sink) Audio.setDefaultSink(node); else Audio.setDefaultSource(node);
    }

    ContentSection {
        SettingsSliderRow {
            text: Translation.tr("Media volume")
            icon: page.mediaMuted || page.mediaVolume <= 0 ? "volume_off" : page.mediaVolume < 0.4 ? "volume_down" : "volume_up"
            iconInteractive: true
            valueText: `${Math.round(page.mediaVolume * 100)}%`
            value: page.mediaVolume
            onMoved: v => page.setMedia(v)
            onIconClicked: page.toggleMediaMute()
        }
        SettingsSliderRow {
            text: Translation.tr("Microphone volume")
            icon: page.micMuted ? "mic_off" : "mic"
            iconInteractive: true
            valueText: `${Math.round(page.micVolume * 100)}%`
            value: page.micVolume
            onMoved: v => page.setMic(v)
            onIconClicked: page.toggleMicMute()
        }
    }

    ContentSection {
        SegmentedRow {
            icon: "do_not_disturb_on"
            title: Translation.tr("Do Not Disturb")
            subtitle: Translation.tr("Silence notifications")
            onClicked: page.openPage("NotificationsConfig")
        }
    }

    ContentSection {
        title: Translation.tr("Media")

        ContentSubsection {
            title: Translation.tr("Output")
            ConfigSelectionArray {
                currentValue: page.fake ? page.fakeOutput : (Audio.sink?.name ?? "")
                options: page.deviceOptions(true)
                onSelected: v => page.pickDevice(true, v)
            }
        }
        ContentSubsection {
            title: Translation.tr("Input")
            ConfigSelectionArray {
                currentValue: page.fake ? page.fakeInput : (Audio.source?.name ?? "")
                options: page.deviceOptions(false)
                onSelected: v => page.pickDevice(false, v)
            }
        }
    }

    ContentSection {
        visible: appRepeater.count > 0
        title: Translation.tr("App volume")

        Repeater {
            id: appRepeater
            model: page.fake ? page.sampleApps : Audio.outputAppNodes
            delegate: SettingsSliderRow {
                id: appRow
                required property var modelData
                readonly property bool isNode: modelData.audio !== undefined
                property real fakeVolume: isNode ? 0 : modelData.volume
                readonly property real level: isNode ? (modelData.audio?.volume ?? 0) : fakeVolume
                readonly property bool muted: isNode && (modelData.audio?.muted ?? false)
                text: isNode ? Audio.appNodeDisplayName(modelData) : modelData.name
                icon: muted ? "volume_off" : "volume_up"
                iconInteractive: isNode
                valueText: `${Math.round(level * 100)}%`
                value: level
                onMoved: v => {
                    if (isNode) { if (modelData.audio) modelData.audio.volume = v; }
                    else fakeVolume = v;
                }
                onIconClicked: if (modelData.audio) modelData.audio.muted = !modelData.audio.muted
            }
        }
    }

    ContentSection {
        title: Translation.tr("Sounds")

        ConfigSwitch {
            text: Translation.tr("Battery alert sounds")
            checked: Config.options.sounds.battery
            onCheckedChanged: Config.options.sounds.battery = checked
            StyledToolTip {
                text: Translation.tr("Play a sound when the battery is low or full")
            }
        }
        ConfigSwitch {
            text: Translation.tr("Timer (Pomodoro) sounds")
            checked: Config.options.sounds.pomodoro
            onCheckedChanged: Config.options.sounds.pomodoro = checked
            StyledToolTip {
                text: Translation.tr("Play a sound when a timer or a Pomodoro phase ends")
            }
        }
    }

    ContentSection {
        visible: page.hasEasyEffects
        title: Translation.tr("Audio")

        SegmentedRow {
            icon: "graphic_eq"
            title: Translation.tr("Equalizer and effects")
            subtitle: Translation.tr("Open EasyEffects")
            onClicked: Quickshell.execDetached(["easyeffects"])
        }
    }
}
