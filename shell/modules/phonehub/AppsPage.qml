import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Cast My Apps: every phone app opens in its own window on the laptop (scrcpy virtual display)
HubPage {
    id: page
    property string query: ""

    readonly property var filtered: (adb?.apps ?? []).filter(a => (query === "" || a.name.toLowerCase().includes(query.toLowerCase()) || a.pkg.includes(query.toLowerCase())))
    // A few expressive shapes, picked per app so the grid feels alive but stable
    readonly property var shapes: [MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Circle, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Pill]

    Component.onCompleted: adb.refresh()

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        MaterialTextField {
            Layout.fillWidth: true
            placeholderText: Translation.tr("Search phone apps")
            onTextChanged: page.query = text
        }
        M3IconButton {
            size: 48
            variant: page.adb.resizableWindows ? "filled" : "tonal"
            toggled: page.adb.resizableWindows
            iconName: page.adb.resizableWindows ? "aspect_ratio" : "crop_portrait"
            onClicked: page.adb.setResizableWindows(!page.adb.resizableWindows)
            StyledToolTip {
                text: page.adb.resizableWindows ? Translation.tr("Resizable windows: the app follows the window (landscape too)\nClick for fixed phone-sized windows")
                    : Translation.tr("Fixed phone-sized windows\nClick for resizable windows (landscape too)")
            }
        }
        M3IconButton {
            size: 48
            variant: "tonal"
            iconName: "refresh"
            enabled: !page.adb.busy
            onClicked: page.adb.refresh()
        }
    }

    // Connection line: which ADB link the windows use
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: -12
        visible: page.adb.serial !== "" || page.adb.busy
        spacing: 8
        MaterialLoadingIndicator {
            visible: page.adb.busy
            implicitSize: 20
        }
        MaterialSymbol {
            visible: !page.adb.busy
            text: page.adb.usb ? "usb" : "wifi"
            iconSize: 18
            color: Appearance.colors.colPrimary
        }
        StyledText {
            text: page.adb.busy ? Translation.tr("Talking to the phone…")
                : page.adb.usb ? Translation.tr("Connected over USB · %1 apps").arg(page.filtered.length)
                : Translation.tr("Connected over Wi-Fi (%1) · %2 apps").arg(page.adb.serial).arg(page.filtered.length)
            color: Appearance.colors.colOnSurfaceVariant
            font.pixelSize: Appearance.typescale.bodySmall.size
        }
    }

    GridLayout {
        Layout.fillWidth: true
        visible: page.filtered.length > 0
        columns: Math.max(3, Math.floor((parent?.width ?? 700) / 118)) // from the column, not itself (no layout loop)
        rowSpacing: 6
        columnSpacing: 6

        Repeater {
            model: page.filtered
            delegate: RippleButton {
                id: tile
                required property var modelData
                required property int index
                readonly property bool open: page.adb.running[modelData.pkg] ?? false
                readonly property int hash: {
                    let h = 0;
                    for (let i = 0; i < modelData.pkg.length; i++)
                        h = (h * 33 + modelData.pkg.charCodeAt(i)) % 1009;
                    return h;
                }
                Layout.fillWidth: true
                implicitHeight: 116
                buttonRadius: 24
                buttonRadiusPressed: 14
                toggled: open
                colBackground: "transparent"
                colBackgroundHover: Appearance.colors.colSurfaceContainerHigh
                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                colRipple: Appearance.colors.colSurfaceContainerHighest
                onClicked: page.adb.launch(modelData)

                contentItem: ColumnLayout {
                    spacing: 8
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 60
                        implicitHeight: 60
                        MaterialShape {
                            anchors.centerIn: parent
                            visible: !appIcon.visible
                            implicitSize: tile.hovered ? 60 : 56
                            shape: page.shapes[tile.hash % page.shapes.length]
                            color: [Appearance.colors.colPrimaryContainer, Appearance.colors.colTertiaryContainer, Appearance.colors.colSecondaryContainer][tile.hash % 3]
                            Behavior on implicitSize {
                                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                            }
                        }
                        Image {
                            id: appIcon
                            anchors.centerIn: parent
                            width: tile.hovered ? 60 : 56
                            height: width
                            visible: status === Image.Ready
                            source: (tile.modelData.icon ?? "") !== "" ? `file://${tile.modelData.icon}` : ""
                            sourceSize.width: 128
                            sourceSize.height: 128
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            Behavior on width {
                                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                            }
                        }
                        StyledText {
                            anchors.centerIn: parent
                            visible: !appIcon.visible
                            text: tile.modelData.name.length > 0 ? tile.modelData.name[0].toUpperCase() : "?"
                            color: [Appearance.colors.colOnPrimaryContainer, Appearance.colors.colOnTertiaryContainer, Appearance.colors.colOnSecondaryContainer][tile.hash % 3]
                            font.pixelSize: 24
                            font.weight: Font.DemiBold
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: tile.modelData.name
                        color: tile.open ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurface
                        font.pixelSize: Appearance.typescale.labelLarge.size
                    }
                }
            }
        }
    }

    EmptyState {
        visible: page.filtered.length === 0 && !page.adb.busy
        icon: page.adb.error !== "" ? "phonelink_off" : "search_off"
        shape: MaterialShape.Shape.Cookie9Sided
        title: page.adb.error !== "" ? Translation.tr("Can't reach the phone") : Translation.tr("No apps found")
        text: page.adb.error !== "" ? page.adb.error : Translation.tr("Try another search.")
    }
}
