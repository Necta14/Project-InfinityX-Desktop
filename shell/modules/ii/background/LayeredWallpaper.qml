import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

/**
 * Animated wallpaper pack of the "layers" type (docs/animated-wallpapers.md): the picture is
 * rebuilt from the pack's level pictures and every level drifts on its own slow waves
 * (assets/shaders/layered-wallpaper.frag). At rest it is the same picture as the still.
 *
 * `packDir` holds manifest.json and the level pictures. `ready` turns true once they are
 * loaded; until then the item draws nothing, so the still wallpaper under it shows.
 */
Item {
    id: root
    property string packDir: ""
    property bool running: true
    property real speed: 0.5 // 1 = waves of about ten seconds
    property real amount: 1 // displacement strength
    property int fps: 30
    property real time: 0

    // From the manifest
    property var colors: []
    property var layerFiles: []
    property real packSpeed: 1
    property real packAmount: 1
    readonly property bool hasSecondPicture: layerFiles.length > 1
    readonly property bool ready: colors.length >= 2 && layerFiles.length >= 1 && maskA.status === Image.Ready
        && (!hasSecondPicture || maskB.status === Image.Ready)

    readonly property real timeWrap: 200 * Math.PI // the shader's waves all repeat over this span

    function tone(i) {
        // Levels the pack does not have are skipped by the shader; any colour will do
        return root.colors.length > 0 ? root.colors[Math.min(i, root.colors.length - 1)] : "#000000";
    }

    FileView {
        path: root.packDir.length > 0 ? `${root.packDir}/manifest.json` : ""
        onLoaded: {
            try {
                const manifest = JSON.parse(text());
                root.packSpeed = Math.max(0.1, Math.min(4, Number(manifest.motion?.speed ?? 1) || 1));
                root.packAmount = Math.max(0.1, Math.min(4, Number(manifest.motion?.amount ?? 1) || 1));
                root.layerFiles = (manifest.layers ?? []).slice(0, 2);
                root.colors = (manifest.colors ?? []).slice(0, 7);
            } catch (e) {
                root.colors = [];
                root.layerFiles = [];
            }
        }
        onLoadFailed: {
            root.colors = [];
            root.layerFiles = [];
        }
    }

    Image {
        id: maskA
        visible: false
        cache: false
        asynchronous: true
        source: root.layerFiles.length > 0 ? `file://${root.packDir}/${root.layerFiles[0]}` : ""
    }
    Image {
        id: maskB
        visible: false
        cache: false
        asynchronous: true
        source: root.hasSecondPicture ? `file://${root.packDir}/${root.layerFiles[1]}` : ""
    }

    // Time advances at a fixed, modest rate: a wallpaper does not need the full refresh rate
    Timer {
        interval: Math.round(1000 / Math.max(5, Math.min(60, root.fps)))
        repeat: true
        running: root.running && root.ready && root.visible
        onTriggered: root.time = (root.time + interval / 1000 * root.speed * root.packSpeed) % root.timeWrap
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.ready
        property var layersA: maskA
        property var layersB: root.hasSecondPicture ? maskB : maskA // unused levels are skipped
        property real time: root.time
        property real amount: root.amount * root.packAmount
        property real levels: Math.max(1, root.colors.length - 1)
        property real aspect: width / Math.max(1, height)
        property color c0: root.tone(0)
        property color c1: root.tone(1)
        property color c2: root.tone(2)
        property color c3: root.tone(3)
        property color c4: root.tone(4)
        property color c5: root.tone(5)
        property color c6: root.tone(6)
        fragmentShader: `file://${Quickshell.shellPath("assets/shaders/layered-wallpaper.frag.qsb")}`
    }
}
