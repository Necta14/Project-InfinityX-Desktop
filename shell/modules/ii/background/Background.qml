pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import qs.modules.common.functions as CF
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs.modules.ii.background.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.background.widgets.weather

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData

        // Hide when fullscreen
        property list<HyprlandWorkspace> workspacesForMonitor: Hyprland.workspaces.values.filter(workspace => workspace.monitor && workspace.monitor.name == monitor.name)
        property var activeWorkspaceWithFullscreen: workspacesForMonitor.filter(workspace => ((workspace.toplevels.values.filter(window => window.wayland?.fullscreen)[0] != undefined) && workspace.active))[0]
        visible: GlobalStates.screenLocked || (!(activeWorkspaceWithFullscreen != undefined)) || !Config?.options.background.hideWhenFullscreen

        // Workspaces
        property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        property list<var> relevantWindows: HyprlandData.windowList.filter(win => win.monitor == monitor?.id && win.workspace.id >= 0).sort((a, b) => a.workspace.id - b.workspace.id)
        property int firstWorkspaceId: relevantWindows[0]?.workspace.id || 1
        property int lastWorkspaceId: relevantWindows[relevantWindows.length - 1]?.workspace.id || 10
        property int workspaceChunkSize: Config?.options.bar.workspaces.shown ?? 10
        property int totalWorkspaces: Math.ceil(lastWorkspaceId / workspaceChunkSize) * workspaceChunkSize
        // Wallpaper
        property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
        property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
        property bool wallpaperSafetyTriggered: {
            const enabled = Config.options.workSafety.enable.wallpaper;
            const sensitiveWallpaper = (CF.StringUtils.stringListContainsSubstring(wallpaperPath.toLowerCase(), Config.options.workSafety.triggerCondition.fileKeywords));
            const sensitiveNetwork = (CF.StringUtils.stringListContainsSubstring(Network.networkName.toLowerCase(), Config.options.workSafety.triggerCondition.networkNameKeywords));
            return enabled && sensitiveWallpaper && sensitiveNetwork;
        }
        readonly property real parallaxRation: Config.options.background.parallax.workspaceZoom
        property real minSuitableScale: 1 // Some reasonable init, to be updated
        property real effectiveWallpaperScale: minSuitableScale * parallaxRation
        property int wallpaperWidth: modelData.width // Some reasonable init value, to be updated
        property int wallpaperHeight: modelData.height // Some reasonable init value, to be updated
        property real scaledWallpaperWidth: wallpaperWidth * effectiveWallpaperScale
        property real scaledWallpaperHeight: wallpaperHeight * effectiveWallpaperScale
        property real parallaxTotalPixelsX: Math.max(0, scaledWallpaperWidth - screen.width)
        property real parallaxTotalPixelsY: Math.max(0, scaledWallpaperHeight - screen.height)
        readonly property bool verticalParallax: (Config.options.background.parallax.autoVertical && wallpaperHeight > wallpaperWidth) || Config.options.background.parallax.vertical
        // Colors
        property bool shouldBlur: (GlobalStates.screenLocked && Config.options.lock.blur.enable && !depthActive)

        // iOS 26-style depth effect: a subject mask of the wallpaper lets the subject cover the lock clock
        readonly property string stateDir: CF.FileUtils.trimFileProtocol(Directories.state) // Directories.* are file:// URLs
        readonly property string depthDir: `${stateDir}/user/generated/wallpaper`
        readonly property string depthMaskPath: `${depthDir}/depth-mask.png`
        readonly property string depthMarkerPath: `${depthDir}/depth-mask.src`
        property string depthMaskFor: ""
        property int depthMaskVersion: 0
        readonly property bool depthWanted: Config.options.lock.depth.enable && !wallpaperIsVideo && wallpaperPath.length > 0
        readonly property var depthMarkerLines: depthMaskFor.split("\n")
        // Ready = mask made for this wallpaper with the selected model (a model change regenerates it)
        readonly property bool depthMaskReady: (depthMarkerLines[0] ?? "").trim() === wallpaperPath
            && ((depthMarkerLines[2] ?? "").trim() || "u2netp") === Config.options.lock.depth.model
        // Like iOS: no depth effect when the subject would hide most of the clock
        readonly property var depthCoverage: (depthMarkerLines[1] ?? "").trim().split(" ").map(Number)
        readonly property real depthClockCoverage: ((Config.options.lock.clock.position ?? "top") === "top" ? depthCoverage[0] : depthCoverage[1]) || 0
        readonly property bool depthActive: depthWanted && depthMaskReady && depthClockCoverage < 0.45
        property bool depthMaskFailed: false // e.g. rembg missing; retried when the wallpaper or option changes
        onDepthWantedChanged: depthMaskFailed = false
        readonly property string depthModel: Config.options.lock.depth.model
        onDepthModelChanged: depthMaskFailed = false
        FileView {
            id: depthMarkerFile
            path: bgRoot.depthMarkerPath
            watchChanges: true
            onFileChanged: reload()
            onLoaded: {
                bgRoot.depthMaskFor = text();
                bgRoot.depthMaskVersion++;
            }
            onLoadFailed: bgRoot.depthMaskFor = ""
        }
        Process {
            id: depthMaskProc
            running: bgRoot.depthWanted && !bgRoot.depthMaskReady && !bgRoot.depthMaskFailed
            command: [`${bgRoot.stateDir}/.venv/bin/python`, Quickshell.shellPath("scripts/images/depth-mask.py"),
                bgRoot.wallpaperPath, bgRoot.depthMaskPath, bgRoot.depthMarkerPath, Config.options.lock.depth.model]
            stderr: StdioCollector {
                onStreamFinished: if (text.length > 0) console.warn(text.trim())
            }
            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0) bgRoot.depthMaskFailed = true;
                depthMarkerFile.reload();
            }
        }
        // Animated wallpaper packs (docs/animated-wallpapers.md): the wallpaper moves only when it
        // is the still of a pack. A pack is either the folder the picture sits in (installed packs)
        // or a folder next to it named "<picture without extension>.animated" (built-in packs).
        readonly property bool animationWanted: Config.options.background.animatedLayers.enable && !wallpaperIsVideo
            && wallpaperPath.length > 0 && !wallpaperSafetyTriggered
        readonly property string wallpaperFileName: wallpaperPath.slice(wallpaperPath.lastIndexOf("/") + 1)
        readonly property string wallpaperFolder: wallpaperPath.slice(0, Math.max(0, wallpaperPath.lastIndexOf("/")))
        readonly property string sidecarPackDir: wallpaperPath.lastIndexOf(".") > wallpaperPath.lastIndexOf("/")
            ? `${wallpaperPath.slice(0, wallpaperPath.lastIndexOf("."))}.animated` : ""
        property string folderPackStill: "" // `still` of the manifest found in the picture's folder
        property string sidecarPackStill: ""
        readonly property string animatedPackDir: {
            if (!animationWanted) return "";
            if (sidecarPackStill === `../${wallpaperFileName}`) return sidecarPackDir;
            if (folderPackStill === wallpaperFileName) return wallpaperFolder;
            return "";
        }
        function packStill(text) {
            try {
                const manifest = JSON.parse(text);
                return (manifest.format === 1 && manifest.type === "layers") ? (manifest.still ?? "") : "";
            } catch (e) {
                return "";
            }
        }
        FileView {
            path: bgRoot.animationWanted && bgRoot.wallpaperFolder.length > 0 ? `${bgRoot.wallpaperFolder}/manifest.json` : ""
            printErrors: false
            onPathChanged: bgRoot.folderPackStill = ""
            onLoaded: bgRoot.folderPackStill = bgRoot.packStill(text())
            onLoadFailed: bgRoot.folderPackStill = ""
        }
        FileView {
            path: bgRoot.animationWanted && bgRoot.sidecarPackDir.length > 0 ? `${bgRoot.sidecarPackDir}/manifest.json` : ""
            printErrors: false
            onPathChanged: bgRoot.sidecarPackStill = ""
            onLoaded: bgRoot.sidecarPackStill = bgRoot.packStill(text())
            onLoadFailed: bgRoot.sidecarPackStill = ""
        }
        property color dominantColor: Appearance.colors.colPrimary // Default, to be changed
        property bool dominantColorIsDark: CF.ColorUtils.contrastRatio("white", dominantColor) >= CF.ColorUtils.contrastRatio("black", dominantColor)
        property color colText: {
            if (wallpaperSafetyTriggered)
                return CF.ColorUtils.mix(Appearance.colors.colOnLayer0, Appearance.colors.colPrimary, 0.75);
            return (GlobalStates.screenLocked && shouldBlur) ? Appearance.colors.colOnLayer0 : CF.ColorUtils.readableOn(Appearance.colors.colPrimary, dominantColor);
        }
        Behavior on colText {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        // Layer props
        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: (GlobalStates.screenLocked && !scaleAnim.running) ? WlrLayer.Overlay : WlrLayer.Bottom
        // WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "quickshell:background"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: {
            if (!bgRoot.wallpaperSafetyTriggered || bgRoot.wallpaperIsVideo)
                return "transparent";
            return CF.ColorUtils.mix(Appearance.colors.colLayer0, Appearance.colors.colPrimary, 0.75);
        }
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        // ---- Theme change transition: the old scene is frozen on top and removed in the "outline
        // first" style: the new wallpaper's subject is drawn in thin lines, the lines thicken, the
        // subject fills in and the rest floods outwards (reveal map + assets/shaders/theme-reveal.frag).
        // Without a map (no Python deps, timeout) a circle opens from the centre instead.
        // The matugen palette morphs meanwhile (MaterialThemeLoader).
        property bool revealActive: false
        property bool revealUsesMap: false
        readonly property string revealMapPath: ThemeProfiles.revealMapFor(wallpaperPath)
        property int revealMapVersion: 0
        property bool revealPending: false
        property real revealProgress: 0
        property real revealStartedAt: 0
        property string lastWallpaperPath: ""
        Component.onCompleted: bgRoot.lastWallpaperPath = bgRoot.wallpaperPath
        readonly property real revealRadius: revealProgress * (Math.hypot(width, height) / 2 + 60)
        function beginThemeReveal(): void {
            const hadPrevious = bgRoot.lastWallpaperPath.length > 0 && bgRoot.lastWallpaperPath !== bgRoot.wallpaperPath;
            bgRoot.lastWallpaperPath = bgRoot.wallpaperPath;
            if (!hadPrevious || !bgRoot.visible || GlobalStates.screenLocked || bgRoot.wallpaperIsVideo)
                return;
            revealAnim.stop();
            bgRoot.revealProgress = 0;
            bgRoot.revealUsesMap = false;
            bgRoot.revealMapVersion++;
            revealMapProc.running = false;
            revealMapProc.running = true; // returns at once when the picker already made the map
            bgRoot.revealActive = true;
            oldScene.scheduleUpdate();
            bgRoot.revealPending = true;
            bgRoot.revealStartedAt = Date.now();
        }
        Process {
            id: revealMapProc
            command: [`${bgRoot.stateDir}/.venv/bin/python`, "-I", Quickshell.shellPath("scripts/images/reveal-map.py"),
                bgRoot.wallpaperPath, bgRoot.revealMapPath, Config.options.lock.depth.model || "u2netp"]
            stderr: StdioCollector {
                onStreamFinished: if (text.length > 0) console.warn(text.trim())
            }
            onExited: (exitCode, exitStatus) => {
                if (exitCode === 0) bgRoot.revealMapVersion++;
            }
        }
        Image { // the map, as a texture for the shader
            id: revealMapImage
            visible: false
            asynchronous: true
            cache: false
            source: bgRoot.revealActive ? `file://${bgRoot.revealMapPath}?v=${bgRoot.revealMapVersion}` : ""
        }
        Timer { // start once the new picture is decoded and sized and the map is loaded
            interval: 50
            repeat: true
            running: bgRoot.revealPending
            onTriggered: {
                const waited = Date.now() - bgRoot.revealStartedAt;
                const pictureReady = wallpaper.status === Image.Ready && !getWallpaperSizeProc.running && waited > 150;
                const mapReady = revealMapImage.status === Image.Ready && !revealMapProc.running;
                // wait up to 5 s for a map being made; then (or with no map possible) use the circle
                const giveUpOnMap = waited > 5000 || (!revealMapProc.running && revealMapImage.status !== Image.Loading && !mapReady && waited > 600);
                if ((pictureReady && (mapReady || giveUpOnMap)) || waited > 7000) {
                    bgRoot.revealPending = false;
                    bgRoot.revealUsesMap = mapReady;
                    revealAnim.duration = mapReady ? 2700 : 950;
                    revealAnim.easing.bezierCurve = mapReady ? [0.25, 0.1, 0.5, 1, 1, 1] : [0.2, 0, 0, 1, 1, 1];
                    revealAnim.start();
                }
            }
        }
        NumberAnimation {
            id: revealAnim
            target: bgRoot
            property: "revealProgress"
            from: 0
            to: 1
            duration: 950
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] // M3 emphasized
            onFinished: bgRoot.revealActive = false
        }

        onWallpaperPathChanged: {
            bgRoot.beginThemeReveal();
            bgRoot.depthMaskFailed = false;
            bgRoot.updateZoomScale();
            // Clock position gets updated after zoom scale is updated
        }

        // Wallpaper zoom scale
        function updateZoomScale() {
            getWallpaperSizeProc.path = bgRoot.wallpaperPath;
            getWallpaperSizeProc.running = true;
        }
        Process {
            id: getWallpaperSizeProc
            property string path: bgRoot.wallpaperPath
            command: ["magick", "identify", "-format", "%w %h", path]
            stdout: StdioCollector {
                id: wallpaperSizeOutputCollector
                onStreamFinished: {
                    const output = wallpaperSizeOutputCollector.text;
                    const [width, height] = output.split(" ").map(Number);
                    const [screenWidth, screenHeight] = [bgRoot.screen.width, bgRoot.screen.height];
                    bgRoot.wallpaperWidth = width;
                    bgRoot.wallpaperHeight = height;

                    // Perfect image; scale = 1
                    // Small picture; scale > 1; will zoom in the picture
                    // Big picture; scale < 1; will zoom out the picture
                    // Choose max number so every side will fit
                    bgRoot.minSuitableScale = Math.max(screenWidth / width, screenHeight / height);
                }
            }
        }

        Item {
            id: sceneRoot
            anchors.fill: parent

            // Wallpaper
            StyledImage {
                id: wallpaper
                visible: opacity > 0 && !blurLoader.active
                // Keep showing the previous picture while the next one decodes (retainWhileLoading),
                // instead of fading to black in between.
                opacity: (status !== Image.Null && status !== Image.Error && !bgRoot.wallpaperIsVideo) ? 1 : 0
                cache: false
                smooth: false

                property int workspaceIndex: (bgRoot.monitor.activeWorkspace?.id ?? 1) - 1
                property real middleFraction: 0.5
                property real fraction: {
                    // 0 - start of the picture
                    // 1 - end of the picture
                    if (bgRoot.totalWorkspaces <= 1) {
                        return middleFraction;
                    }
                    return Math.max(0, Math.min(1, workspaceIndex / (bgRoot.totalWorkspaces - 1)));
                }

                property real usedFractionX: {
                    let usedFraction = middleFraction;
                    if (Config.options.background.parallax.enableWorkspace && !bgRoot.verticalParallax) {
                        usedFraction = fraction;
                    }
                    if (Config.options.background.parallax.enableSidebar) {
                        let sidebarFraction = bgRoot.parallaxRation / bgRoot.workspaceChunkSize / 2;
                        usedFraction += (sidebarFraction * GlobalStates.sidebarRightOpen - sidebarFraction * GlobalStates.sidebarLeftOpen);
                    }
                    return Math.max(0, Math.min(1, usedFraction));
                }
                property real usedFractionY: {
                    let usedFraction = middleFraction;
                    if (Config.options.background.parallax.enableWorkspace && bgRoot.verticalParallax) {
                        usedFraction = fraction;
                    }
                    return Math.max(0, Math.min(1, usedFraction));
                }

                x: {
                    if (bgRoot.screen.width > width) {
                        // Center the picture
                        return (bgRoot.screen.width - width) / 2;
                    }
                    return - bgRoot.parallaxTotalPixelsX * usedFractionX;
                }
                y: {
                    if (bgRoot.screen.height > height) {
                        // Center the picture
                        return (bgRoot.screen.height - height) / 2;
                    }
                    return - bgRoot.parallaxTotalPixelsY * usedFractionY;
                }

                source: bgRoot.wallpaperSafetyTriggered ? "" : bgRoot.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                Behavior on x {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.OutCubic
                    }
                }
                width: bgRoot.scaledWallpaperWidth
                height: bgRoot.scaledWallpaperHeight
            }

            // Animated pack, drawn over the still picture (which stays as the fallback and the blur source)
            Loader {
                active: bgRoot.animatedPackDir.length > 0
                visible: wallpaper.visible
                x: wallpaper.x
                y: wallpaper.y
                width: wallpaper.width
                height: wallpaper.height
                sourceComponent: LayeredWallpaper {
                    packDir: bgRoot.animatedPackDir
                    speed: Config.options.background.animatedLayers.speed / 100 * 0.5
                    amount: Config.options.background.animatedLayers.amount / 100
                    fps: Config.options.background.animatedLayers.fps
                    running: bgRoot.visible && !(Config.options.background.animatedLayers.pauseOnBattery && Battery.available && !Battery.isPluggedIn)
                }
            }

            Loader {
                id: blurLoader
                active: Config.options.lock.blur.enable && !bgRoot.depthActive && (GlobalStates.screenLocked || scaleAnim.running)
                anchors.fill: wallpaper
                scale: GlobalStates.screenLocked ? Config.options.lock.blur.extraZoom : 1
                Behavior on scale {
                    NumberAnimation {
                        id: scaleAnim
                        duration: 400
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                    }
                }
                sourceComponent: GaussianBlur {
                    source: wallpaper
                    radius: GlobalStates.screenLocked ? Config.options.lock.blur.radius : 0
                    samples: radius * 2 + 1

                    Rectangle {
                        opacity: GlobalStates.screenLocked ? 1 : 0
                        anchors.fill: parent
                        color: CF.ColorUtils.transparentize(Appearance.colors.colLayer0, 0.7)
                    }
                }
            }

            // Weather effects over the wallpaper, under the clock (lock screen only, off by default)
            Loader {
                anchors.fill: parent
                active: GlobalStates.screenLocked && Config.options.lock.weatherFx.enable && !bgRoot.wallpaperSafetyTriggered
                sourceComponent: WeatherEffect {
                    running: GlobalStates.screenLocked && bgRoot.visible && !Battery.isLowAndNotCharging
                    effect: Config.options.lock.weatherFx.effect
                    intensity: Config.options.lock.weatherFx.intensity
                }
            }

            WidgetCanvas {
                id: widgetCanvas
                width: parent.width
                height: parent.height
                readonly property real parallaxFactor: {
                    var f = Config.options.background.parallax.widgetsFactor;
                    return f / bgRoot.parallaxRation;
                }
                readonly property real baseWallpaperOffsetX: (bgRoot.screen.width - wallpaper.width) / 2
                readonly property real baseWallpaperOffsetY: (bgRoot.screen.height - wallpaper.height) / 2
                readonly property real wallpaperTotalOffsetX: wallpaper.x - baseWallpaperOffsetX
                readonly property real wallpaperTotalOffsetY: wallpaper.y - baseWallpaperOffsetY
                readonly property bool locked: GlobalStates.screenLocked
                x: wallpaperTotalOffsetX * parallaxFactor * !locked
                y: wallpaperTotalOffsetY * parallaxFactor * !locked

                transitions: Transition {
                    PropertyAnimation {
                        properties: "width,height"
                        duration: Appearance.animation.elementMove.duration
                        easing.type: Appearance.animation.elementMove.type
                        easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                    }
                    AnchorAnimation {
                        duration: Appearance.animation.elementMove.duration
                        easing.type: Appearance.animation.elementMove.type
                        easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                    }
                }

                FadeLoader {
                    shown: Config.options.background.widgets.weather.enable
                    sourceComponent: WeatherWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: Config.options.background.widgets.clock.enable
                    sourceComponent: ClockWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                        wallpaperSafetyTriggered: bgRoot.wallpaperSafetyTriggered
                    }
                }
            }

            // Depth effect: the wallpaper's subject, cut out by the mask, drawn above the clock
            Loader {
                id: depthLoader
                active: GlobalStates.screenLocked && bgRoot.depthActive && !bgRoot.wallpaperSafetyTriggered
                x: wallpaper.x
                y: wallpaper.y
                width: wallpaper.width
                height: wallpaper.height
                sourceComponent: Item {
                    Image {
                        id: subjectSource
                        anchors.fill: parent
                        visible: false
                        cache: false
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        source: bgRoot.wallpaperPath
                    }
                    Image {
                        id: subjectMask
                        anchors.fill: parent
                        visible: false
                        cache: false
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        source: `file://${bgRoot.depthMaskPath}?v=${bgRoot.depthMaskVersion}`
                    }
                    OpacityMask {
                        anchors.fill: parent
                        visible: subjectSource.status === Image.Ready && subjectMask.status === Image.Ready
                        source: subjectSource
                        maskSource: subjectMask
                    }
                }
            }
        }

        // Theme change overlay (see beginThemeReveal)
        Item {
            id: revealMask
            anchors.fill: parent
            visible: false
            layer.enabled: bgRoot.revealActive
            Rectangle {
                x: bgRoot.width / 2 - bgRoot.revealRadius
                y: bgRoot.height / 2 - bgRoot.revealRadius
                width: bgRoot.revealRadius * 2
                height: width
                radius: width / 2
                color: "white"
                antialiasing: true
            }
        }
        // The frozen snapshot goes straight into MultiEffect: wrapped in a layer, a non-live
        // ShaderEffectSource never shows its scheduled update (checked headless).
        ShaderEffectSource {
            id: oldScene
            anchors.fill: parent
            sourceItem: bgRoot.revealActive ? sceneRoot : null
            live: false
            hideSource: false
            visible: false
        }
        ShaderEffect { // "outline first" reveal
            anchors.fill: parent
            visible: bgRoot.revealActive && bgRoot.revealUsesMap
            property var source: oldScene
            property var revealMap: revealMapImage
            property real progress: bgRoot.revealProgress
            property real softness: 0.012
            property rect mapRect: Qt.rect(wallpaper.x / Math.max(1, width), wallpaper.y / Math.max(1, height),
                wallpaper.width / Math.max(1, width), wallpaper.height / Math.max(1, height))
            property color lineColor: Qt.rgba(1, 1, 1, 0.95)
            fragmentShader: Qt.resolvedUrl(Quickshell.shellPath("assets/shaders/theme-reveal.frag.qsb"))
        }
        MultiEffect { // fallback: circle from the centre
            anchors.fill: parent
            visible: bgRoot.revealActive && !bgRoot.revealUsesMap // also covers the wait (progress 0 = all old)
            source: oldScene
            maskEnabled: true
            maskInverted: true
            maskSource: revealMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        Rectangle { // thin accent ring riding the edge of the reveal
            visible: bgRoot.revealActive && !bgRoot.revealUsesMap && bgRoot.revealProgress > 0
            x: bgRoot.width / 2 - bgRoot.revealRadius
            y: bgRoot.height / 2 - bgRoot.revealRadius
            width: bgRoot.revealRadius * 2
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 3
            border.color: Appearance.colors.colPrimary
            opacity: 0.7 * (1 - bgRoot.revealProgress)
            antialiasing: true
        }
    }
}
