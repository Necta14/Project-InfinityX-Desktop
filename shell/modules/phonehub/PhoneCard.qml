import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell
import QtQuick.Layouts

// Left column: the phone itself. Hero shape, live status, battery ring, signal, quick actions, media.
Rectangle {
    id: root
    required property var hub
    property var adb: null // AdbBridge: detailed status (4G+/5G, operator), audio, DND
    signal sendFilesRequested

    readonly property bool connected: hub?.connected ?? false
    readonly property bool hasPhone: (hub?.deviceId ?? "") !== ""

    color: Appearance.colors.colSurfaceContainer
    radius: Appearance.shape.extraLarge

    StyledFlickable {
        id: cardScroll
        anchors.fill: parent
        anchors.margins: 20
        clip: true
        contentHeight: cardColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: cardColumn
        width: cardScroll.width
        spacing: 16

        // Hero: rotating cookie behind the phone glyph; calmer and grey when the phone is away
        Item {
            Layout.alignment: Qt.AlignHCenter
            readonly property real heroSize: root.height > 760 ? 168 : 120 // room for the tiles on short windows
            implicitWidth: heroSize
            implicitHeight: heroSize

            MaterialShape {
                id: heroShape
                anchors.centerIn: parent
                implicitSize: parent.heroSize - 8
                shape: root.connected ? MaterialShape.Shape.Cookie12Sided : MaterialShape.Shape.Cookie7Sided
                color: root.connected ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSurfaceContainerHighest
                Behavior on color {
                    animation: Appearance.animation.effectsSlow.colorAnimation.createObject(this)
                }
                RotationAnimation on rotation {
                    running: root.connected
                    from: 0
                    to: 360
                    duration: 24000
                    loops: Animation.Infinite
                }
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: !root.hasPhone ? "add_to_home_screen" : root.connected ? "smartphone" : "phonelink_off"
                iconSize: 64
                fill: root.connected ? 1 : 0
                color: root.connected ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurfaceVariant
            }
            // Charging badge
            Rectangle {
                visible: root.connected && (root.hub?.batteryCharging ?? false)
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 14
                }
                width: 40
                height: 40
                radius: 20
                color: Appearance.colors.colTertiary
                border.width: 3
                border.color: root.color
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "bolt"
                    iconSize: 22
                    fill: 1
                    color: Appearance.colors.colOnTertiary
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.hasPhone ? root.hub.deviceName : Translation.tr("No phone yet")
                color: Appearance.colors.colOnSurface
                font.family: Appearance.font.family.title
                font.pixelSize: Appearance.typescale.headlineSmall.size
            }
            Rectangle { // Status chip
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 28
                implicitWidth: chipRow.implicitWidth + 24
                radius: 14
                color: root.connected ? Appearance.colors.colSecondaryContainer : Appearance.colors.colSurfaceContainerHighest
                RowLayout {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {
                        implicitWidth: 8
                        implicitHeight: 8
                        radius: 4
                        color: root.connected ? Appearance.colors.colPrimary : Appearance.colors.colOutline
                    }
                    StyledText {
                        text: !(root.hub?.daemonAvailable ?? false) ? Translation.tr("Service not installed")
                            : !root.hasPhone ? Translation.tr("Not paired")
                            : root.connected ? Translation.tr("Connected") : Translation.tr("Not reachable")
                        color: root.connected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
                        font.pixelSize: Appearance.typescale.labelLarge.size
                        font.weight: Appearance.typescale.labelLarge.weight
                    }
                }
            }
        }

        // Battery + signal
        RowLayout {
            Layout.fillWidth: true
            visible: root.connected
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 84
                radius: 20
                color: Appearance.colors.colSurfaceContainerHigh
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10
                    CircularProgress {
                        implicitSize: 48
                        lineWidth: 5
                        value: Math.max(0, root.hub?.batteryCharge ?? 0) / 100
                        colPrimary: (root.hub?.batteryCharge ?? 100) <= 15 ? Appearance.colors.colError : Appearance.colors.colPrimary
                        colSecondary: Appearance.colors.colSecondaryContainer
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.hub?.batteryCharging ? "bolt" : "battery_android_full"
                            iconSize: 18
                            fill: 1
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }
                    ColumnLayout {
                        spacing: 0
                        StyledText {
                            text: (root.hub?.batteryCharge ?? -1) >= 0 ? `${root.hub.batteryCharge}%` : "–"
                            color: Appearance.colors.colOnSurface
                            font.pixelSize: Appearance.typescale.titleLarge.size
                        }
                        StyledText {
                            text: root.hub?.batteryCharging ? Translation.tr("Charging") : Translation.tr("Battery")
                            color: Appearance.colors.colOnSurfaceVariant
                            font.pixelSize: Appearance.typescale.bodySmall.size
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 84
                radius: 20
                color: Appearance.colors.colSurfaceContainerHigh
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10
                    MaterialSymbol {
                        readonly property int s: root.hub?.networkStrength ?? -1
                        text: s < 0 ? "signal_cellular_off" : `signal_cellular_${Math.min(4, s)}_bar`
                        iconSize: 30
                        fill: 1
                        color: Appearance.colors.colPrimary
                    }
                    ColumnLayout {
                        spacing: 0
                        StyledText {
                            // What the phone's status bar shows (4G+, 5G...), else KDE Connect's type
                            text: (root.adb?.status?.network ?? "") !== "" ? root.adb.status.network
                                : (root.hub?.networkType ?? "") !== "" ? root.hub.networkType : "–"
                            color: Appearance.colors.colOnSurface
                            font.pixelSize: Appearance.typescale.titleLarge.size
                        }
                        StyledText {
                            Layout.maximumWidth: 90
                            elide: Text.ElideRight
                            text: (root.adb?.status?.operator ?? "") !== "" ? root.adb.status.operator : Translation.tr("Mobile network")
                            color: Appearance.colors.colOnSurfaceVariant
                            font.pixelSize: Appearance.typescale.bodySmall.size
                        }
                    }
                }
            }
        }

        // Volume: the phone's media volume (also what reaches the laptop) and, while the phone's
        // sound plays here, an extra laptop-side boost up to 150%
        Rectangle {
            Layout.fillWidth: true
            visible: root.connected && (root.adb?.status?.volumeMax ?? 0) > 0
            implicitHeight: volumeColumn.implicitHeight + 24
            radius: 20
            color: Appearance.colors.colSurfaceContainerHigh
            ColumnLayout {
                id: volumeColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    margins: 12
                }
                spacing: 8
                StyledText {
                    Layout.leftMargin: 4
                    text: Translation.tr("Phone volume · %1/%2").arg(phoneVolume.value.toFixed(0)).arg(phoneVolume.to)
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelMedium.size
                }
                StyledSlider {
                    id: phoneVolume
                    Layout.fillWidth: true
                    configuration: StyledSlider.Configuration.M
                    insetIcon: value === 0 ? "volume_off" : value < to / 2 ? "volume_down" : "volume_up"
                    from: 0
                    to: root.adb?.status?.volumeMax ?? 15
                    stepSize: 1
                    usePercentTooltip: false
                    // follow the phone, except while the user drags
                    Binding on value {
                        when: !phoneVolume.pressed
                        value: root.adb?.status?.volume ?? 0
                    }
                    onMoved: volumeDebounce.restart()
                    Timer {
                        id: volumeDebounce
                        interval: 120
                        onTriggered: root.adb.setPhoneVolume(phoneVolume.value)
                    }
                }
                StyledText {
                    Layout.leftMargin: 4
                    visible: root.adb?.audioOnLaptop ?? false
                    text: Translation.tr("Boost on the laptop · %1%").arg(Math.round(gain.value * 100))
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelMedium.size
                }
                StyledSlider {
                    id: gain
                    Layout.fillWidth: true
                    visible: root.adb?.audioOnLaptop ?? false
                    configuration: StyledSlider.Configuration.S
                    from: 0
                    to: 1.5
                    stopIndicatorValues: [1]
                    value: root.adb?.laptopGain ?? 1
                    onMoved: root.adb.setLaptopGain(value)
                }
            }
        }

        // Quick actions
        GridLayout {
            Layout.fillWidth: true
            visible: root.connected
            columns: 2
            rowSpacing: 8
            columnSpacing: 8
            // The phone's music in high quality: the laptop acts as a Bluetooth speaker
            ActionTile {
                Layout.columnSpan: 2
                iconName: root.adb?.audioBluetooth ? "bluetooth_connected" : "bluetooth"
                label: root.adb?.audioBluetooth ? Translation.tr("Bluetooth sound: on") : Translation.tr("Sound via Bluetooth")
                emphasized: root.adb?.audioBluetooth ?? false
                onClicked: root.adb.toggleAudioBluetooth()
            }
            // Second screen over the USB cable only (2400×1080 @ 120 Hz, with touch)
            ActionTile {
                Layout.columnSpan: 2
                iconName: root.adb?.displayActive ? "desktop_access_disabled" : "add_to_queue"
                label: root.adb?.displayActive ? Translation.tr("Stop second screen")
                    : root.adb?.usbAvailable ? Translation.tr("Use as second screen") : Translation.tr("Second screen: plug in the cable")
                emphasized: root.adb?.displayActive ?? false
                enabled: (root.adb?.displayActive || root.adb?.usbAvailable) ?? false
                onClicked: root.adb.toggleDisplay()
            }
            ActionTile {
                iconName: "ring_volume"
                label: Translation.tr("Ring")
                onClicked: root.hub.ring()
            }
            ActionTile {
                iconName: "content_paste_go"
                label: Translation.tr("Send clipboard")
                onClicked: root.hub.sendClipboard()
            }
            ActionTile {
                iconName: "upload_file"
                label: Translation.tr("Send files")
                onClicked: root.sendFilesRequested()
            }
            ActionTile {
                iconName: "folder_open"
                label: Translation.tr("Browse")
                onClicked: root.hub.browse()
            }
            // Toggles: filled while active
            ActionTile {
                iconName: "headphones"
                label: root.adb?.audioOnLaptop ? Translation.tr("Sound here") : Translation.tr("Sound on laptop")
                emphasized: root.adb?.audioOnLaptop ?? false
                enabled: (root.adb?.serial ?? "") !== ""
                onClicked: root.adb.toggleAudio()
            }
            ActionTile {
                iconName: "phone_in_talk"
                label: root.adb?.audioOnPhone ? Translation.tr("Laptop on phone") : Translation.tr("Sound on phone")
                emphasized: root.adb?.audioOnPhone ?? false
                enabled: (root.adb?.serial ?? "") !== ""
                onClicked: root.adb.toggleAudioToPhone()
            }
            ActionTile {
                iconName: "screenshot_monitor"
                label: Translation.tr("Phone screenshot")
                enabled: (root.adb?.serial ?? "") !== ""
                onClicked: Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "phone-screenshot"])
            }
            ActionTile {
                readonly property bool dnd: (root.adb?.status?.dnd ?? 0) > 0
                iconName: dnd ? "do_not_disturb_on" : "do_not_disturb_off"
                label: Translation.tr("Do Not Disturb")
                emphasized: dnd
                enabled: (root.adb?.serial ?? "") !== ""
                onClicked: root.adb.setDnd(!dnd)
            }
        }

        // Now playing on the phone
        Rectangle {
            Layout.fillWidth: true
            visible: root.connected && (root.hub?.mediaAvailable ?? false)
            implicitHeight: mediaRow.implicitHeight + 24
            radius: 20
            color: Appearance.colors.colTertiaryContainer
            RowLayout {
                id: mediaRow
                anchors {
                    fill: parent
                    margins: 12
                }
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.hub?.mediaTitle ?? ""
                        color: Appearance.colors.colOnTertiaryContainer
                        font.pixelSize: Appearance.typescale.titleSmall.size
                        font.weight: Appearance.typescale.titleSmall.weight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.hub?.mediaArtist ?? ""
                        color: Appearance.colors.colOnTertiaryContainer
                        opacity: 0.8
                        font.pixelSize: Appearance.typescale.bodySmall.size
                    }
                }
                M3IconButton {
                    size: 32
                    variant: "standard"
                    iconName: "skip_previous"
                    onClicked: root.hub.mediaAction("Previous")
                }
                M3IconButton {
                    size: 40
                    shape: "square"
                    variant: "filled"
                    iconName: root.hub?.mediaPlaying ? "pause" : "play_arrow"
                    onClicked: root.hub.mediaAction("PlayPause")
                }
                M3IconButton {
                    size: 32
                    variant: "standard"
                    iconName: "skip_next"
                    onClicked: root.hub.mediaAction("Next")
                }
            }
        }

    }
    }
}
