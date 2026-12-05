import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

HubPage {
    id: page

    readonly property var paired: (hub?.devices ?? []).filter(d => d.paired)
    readonly property var available: (hub?.devices ?? []).filter(d => !d.paired && d.reachable)

    component DeviceRow: Rectangle {
        id: row
        required property var device
        property bool first: false
        property bool last: false
        Layout.fillWidth: true
        implicitHeight: 76
        color: Appearance.colors.colSegmentFill
        topLeftRadius: first ? 24 : 6
        topRightRadius: first ? 24 : 6
        bottomLeftRadius: last ? 24 : 6
        bottomRightRadius: last ? 24 : 6

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 16
                rightMargin: 12
            }
            spacing: 16
            Rectangle {
                implicitWidth: 44
                implicitHeight: 44
                radius: 22
                color: row.device.reachable ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSurfaceContainerHighest
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: row.device.iconName.includes("tablet") ? "tablet_android" : row.device.iconName.includes("laptop") || row.device.iconName.includes("computer") ? "laptop" : "smartphone"
                    iconSize: 24
                    color: row.device.reachable ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurfaceVariant
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: row.device.name
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.titleSmall.size
                    font.weight: Appearance.typescale.titleSmall.weight
                }
                StyledText {
                    text: row.device.pairRequested ? Translation.tr("Waiting for the phone to accept…")
                        : row.device.paired ? (row.device.reachable ? Translation.tr("Paired · connected") : Translation.tr("Paired · not reachable"))
                        : Translation.tr("Available")
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.bodySmall.size
                }
            }
            M3Button {
                visible: !row.device.paired && !row.device.pairRequested
                variant: "filled"
                size: 40
                iconName: "link"
                label: Translation.tr("Pair")
                onClicked: page.hub.requestPairing(row.device.id)
            }
            M3Button {
                visible: row.device.pairRequested
                variant: "text"
                size: 40
                label: Translation.tr("Cancel")
                onClicked: page.hub.rejectPairing(row.device.id)
            }
            M3IconButton {
                visible: row.device.paired
                size: 40
                variant: "standard"
                iconName: "link_off"
                onClicked: page.hub.unpair(row.device.id)
                StyledToolTip {
                    text: Translation.tr("Unpair")
                }
            }
        }
    }

    SectionCard {
        title: Translation.tr("Your devices")
        visible: page.paired.length > 0
        Repeater {
            model: page.paired
            delegate: DeviceRow {
                required property var modelData
                required property int index
                device: modelData
                first: index === 0
                last: index === page.paired.length - 1
            }
        }
    }

    SectionCard {
        title: Translation.tr("Available on this network")
        actionText: Translation.tr("Refresh")
        onActionClicked: page.hub.refreshDevices()
        visible: page.available.length > 0
        Repeater {
            model: page.available
            delegate: DeviceRow {
                required property var modelData
                required property int index
                device: modelData
                first: index === 0
                last: index === page.available.length - 1
            }
        }
    }

    EmptyState {
        visible: page.available.length === 0 && page.paired.length === 0
        icon: "wifi_find"
        shape: MaterialShape.Shape.Cookie12Sided
        title: Translation.tr("Looking for devices…")
        text: Translation.tr("Open Phone Hub or KDE Connect on the phone. Both devices must be on the same Wi-Fi or the phone's hotspot.")
        M3Button {
            variant: "tonal"
            size: 40
            iconName: "refresh"
            label: Translation.tr("Refresh")
            onClicked: page.hub.refreshDevices()
        }
    }
}
