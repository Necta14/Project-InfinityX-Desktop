//@ pragma UseQApplication
//@ pragma AppId phonehub
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_SCALE_FACTOR=1

// Phone Hub: the laptop side of the phone ecosystem (Googlebook-style). Backend = the Phone Hub
// daemon (a KDE Connect fork, shipped separately) + ADB/scrcpy for apps in windows.
// Launch: qs -p ~/.config/quickshell/infinityx/phonehub.qml   (F10 toggles it)
// PHONEHUB_MOCK=1 shows a fake phone (screenshots); PHONEHUB_PAGE=<id> picks the start page.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.phonehub

ApplicationWindow {
    id: root
    readonly property bool mock: Quickshell.env("PHONEHUB_MOCK") === "1"
    readonly property var hub: backendLoader.item
    readonly property var pages: [
        { id: "home", name: Translation.tr("Home"), icon: "home", component: "modules/phonehub/HomePage.qml" },
        { id: "notifications", name: Translation.tr("Notifications"), icon: "notifications", component: "modules/phonehub/NotificationsPage.qml" },
        { id: "apps", name: Translation.tr("Apps"), icon: "apps", component: "modules/phonehub/AppsPage.qml" },
        { id: "files", name: Translation.tr("Files"), icon: "folder", component: "modules/phonehub/FilesPage.qml" },
        { id: "devices", name: Translation.tr("Devices"), icon: "devices", component: "modules/phonehub/DevicesPage.qml" }
    ]
    property int currentPage: Math.max(0, pages.findIndex(p => p.id === (Quickshell.env("PHONEHUB_PAGE") ?? "home")))

    function openPage(id) {
        const i = pages.findIndex(p => p.id === id);
        if (i >= 0)
            currentPage = i;
    }

    visible: true
    title: "Phone Hub"
    onClosing: Qt.quit()
    minimumWidth: 860
    minimumHeight: 600
    width: 1180
    height: 780
    color: Appearance.m3colors.m3background

    Component.onCompleted: MaterialThemeLoader.reapplyTheme()

    // Backend: the real daemon, or the mock; offline when the daemon's QML module is missing
    Loader {
        id: backendLoader
        source: root.mock ? "modules/phonehub/PhoneHubMock.qml" : "modules/phonehub/PhoneHubBackend.qml"
        onStatusChanged: {
            if (status === Loader.Error && !root.mock)
                source = "modules/phonehub/PhoneHubOffline.qml";
        }
    }
    AdbBridge {
        id: adb
        mock: root.mock
        watchStatus: root.visible
        Component.onCompleted: connect()
    }

    Shortcut {
        sequences: [StandardKey.Close, "Escape"]
        onActivated: root.close()
    }
    Shortcut {
        sequence: "Ctrl+Tab"
        onActivated: root.currentPage = (root.currentPage + 1) % root.pages.length
    }

    RowLayout {
        anchors {
            fill: parent
            margins: 12
        }
        spacing: 12

        PhoneCard {
            Layout.fillHeight: true
            Layout.preferredWidth: 340
            hub: root.hub
            adb: adb
            onSendFilesRequested: root.openPage("files")
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Header: expressive title + connected tab group (M3 Expressive button group)
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.topMargin: 4
                spacing: 16

                StyledText {
                    Layout.fillWidth: true
                    text: root.pages[root.currentPage].name
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnSurface
                    font.family: Appearance.font.family.title
                    font.pixelSize: Appearance.typescale.displaySmall.size
                }

                Row {
                    id: tabs
                    spacing: 2
                    Repeater {
                        model: root.pages
                        delegate: RippleButton {
                            id: tab
                            required property var modelData
                            required property int index
                            readonly property bool selected: root.currentPage === index
                            readonly property bool first: index === 0
                            readonly property bool last: index === root.pages.length - 1
                            implicitHeight: 48
                            implicitWidth: selected ? tabRow.implicitWidth + 36 : 56
                            buttonRadius: selected ? 24 : (first || last ? 20 : 8)
                            buttonRadiusPressed: 6
                            toggled: selected
                            colBackground: Appearance.colors.colSurfaceContainerHigh
                            colBackgroundHover: Appearance.colors.colSurfaceContainerHighestHover
                            colBackgroundToggled: Appearance.colors.colPrimary
                            colBackgroundToggledHover: Appearance.colors.colPrimaryHover
                            onClicked: root.currentPage = index
                            Behavior on implicitWidth {
                                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                            }
                            Behavior on buttonRadius {
                                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                            }
                            contentItem: Item {
                                RowLayout {
                                    id: tabRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    MaterialSymbol {
                                        text: tab.modelData.icon
                                        iconSize: 22
                                        fill: tab.selected ? 1 : 0
                                        color: tab.selected ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSurfaceVariant
                                    }
                                    StyledText {
                                        visible: tab.selected
                                        text: tab.modelData.name
                                        color: Appearance.colors.colOnPrimary
                                        font.pixelSize: Appearance.typescale.labelLarge.size
                                        font.weight: Appearance.typescale.labelLarge.weight
                                    }
                                }
                                // Unread badge on Notifications
                                Rectangle {
                                    visible: tab.modelData.id === "notifications" && !tab.selected && (root.hub?.notificationCount ?? 0) > 0
                                    anchors {
                                        top: parent.top
                                        right: parent.right
                                        topMargin: 6
                                        rightMargin: 8
                                    }
                                    width: Math.max(18, badgeText.implicitWidth + 8)
                                    height: 18
                                    radius: 9
                                    color: Appearance.colors.colError
                                    StyledText {
                                        id: badgeText
                                        anchors.centerIn: parent
                                        text: root.hub?.notificationCount ?? 0
                                        color: Appearance.colors.colOnError
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                            StyledToolTip {
                                text: tab.modelData.name
                                visible: tab.hovered && !tab.selected
                            }
                        }
                    }
                }
            }

            // Phone call: answer / decline from the laptop (the call audio stays on the phone)
            Rectangle {
                Layout.fillWidth: true
                visible: adb.ringing || adb.inCall
                implicitHeight: callRow.implicitHeight + 24
                radius: 28
                color: adb.ringing ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
                RowLayout {
                    id: callRow
                    anchors {
                        fill: parent
                        margins: 12
                        leftMargin: 16
                    }
                    spacing: 14
                    MaterialShape {
                        implicitSize: 48
                        shape: MaterialShape.Shape.Cookie9Sided
                        color: adb.ringing ? Appearance.colors.colPrimary : Appearance.colors.colSecondary
                        RotationAnimation on rotation {
                            running: adb.ringing
                            from: 0
                            to: 360
                            duration: 2400
                            loops: Animation.Infinite
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            rotation: -parent.rotation
                            text: adb.ringing ? "ring_volume" : "call"
                            iconSize: 24
                            fill: 1
                            color: adb.ringing ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondary
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            text: adb.ringing ? Translation.tr("Incoming call") : Translation.tr("Call in progress")
                            color: adb.ringing ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
                            font.pixelSize: Appearance.typescale.titleMedium.size
                            font.weight: Appearance.typescale.titleMedium.weight
                        }
                        StyledText {
                            visible: text !== ""
                            text: adb.status.incoming ?? ""
                            color: adb.ringing ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
                            font.pixelSize: Appearance.typescale.bodyMedium.size
                        }
                    }
                    M3Button {
                        variant: "filled"
                        danger: true
                        size: 48
                        iconName: "call_end"
                        label: adb.ringing ? Translation.tr("Decline") : Translation.tr("Hang up")
                        onClicked: adb.endCall()
                    }
                    M3Button {
                        visible: adb.ringing
                        variant: "filled"
                        size: 48
                        iconName: "call"
                        label: Translation.tr("Answer")
                        onClicked: adb.answerCall()
                    }
                }
            }

            // Incoming pairing request: shown on every page
            Rectangle {
                Layout.fillWidth: true
                visible: !!(root.hub?.incomingPairRequest)
                implicitHeight: pairRow.implicitHeight + 24
                radius: 24
                color: Appearance.colors.colTertiaryContainer
                RowLayout {
                    id: pairRow
                    anchors {
                        fill: parent
                        margins: 12
                        leftMargin: 18
                    }
                    spacing: 12
                    MaterialSymbol {
                        text: "phonelink_lock"
                        iconSize: 26
                        color: Appearance.colors.colOnTertiaryContainer
                    }
                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: Translation.tr("%1 wants to pair. Check that the same key is shown on the phone: %2").arg(root.hub?.incomingPairRequest?.name ?? "").arg(root.hub?.verificationKey ?? "")
                        color: Appearance.colors.colOnTertiaryContainer
                        font.pixelSize: Appearance.typescale.bodyMedium.size
                    }
                    M3Button {
                        variant: "text"
                        size: 40
                        label: Translation.tr("Reject")
                        onClicked: root.hub.rejectPairing(root.hub.incomingPairRequest.id)
                    }
                    M3Button {
                        variant: "filled"
                        size: 40
                        iconName: "check"
                        label: Translation.tr("Accept")
                        onClicked: root.hub.acceptPairing(root.hub.incomingPairRequest.id)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Appearance.m3colors.m3surfaceContainerLow
                radius: Appearance.shape.extraLarge
                clip: true

                Loader {
                    id: pageLoader
                    anchors.fill: parent
                    anchors.topMargin: 16
                    readonly property string wanted: root.pages[root.currentPage].component
                    onWantedChanged: switchAnim.restart()
                    Component.onCompleted: setSource(wanted, { hub: Qt.binding(() => root.hub), adb: adb })

                    onLoaded: {
                        if (item.openPage)
                            item.openPage.connect(root.openPage);
                    }

                    SequentialAnimation {
                        id: switchAnim
                        NumberAnimation {
                            target: pageLoader
                            property: "opacity"
                            to: 0
                            duration: 90
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.emphasizedAccel
                        }
                        ScriptAction {
                            script: pageLoader.setSource(pageLoader.wanted, { hub: Qt.binding(() => root.hub), adb: adb })
                        }
                        PropertyAction {
                            target: pageLoader
                            property: "anchors.topMargin"
                            value: 40
                        }
                        ParallelAnimation {
                            NumberAnimation {
                                target: pageLoader
                                property: "opacity"
                                to: 1
                                duration: 260
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                            }
                            NumberAnimation {
                                target: pageLoader
                                property: "anchors.topMargin"
                                to: 16
                                duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                            }
                        }
                    }
                }
            }
        }
    }
}
