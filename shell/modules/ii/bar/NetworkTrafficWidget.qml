import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

/**
 * Live upload/download speed pill for the (horizontal) bar. Holds a reference on the
 * NetworkTraffic service while it exists, so the service polls only when this is loaded.
 * Everything below `cfg` can be overridden (the preview does, with fake rates).
 */
Item {
    id: root

    readonly property var cfg: Config.options.bar.networkTraffic
    property bool live: true // false: show the rx/tx given below instead of the service
    property real rx: NetworkTraffic.rxRate
    property real tx: NetworkTraffic.txRate
    property int mode: cfg.mode // 1: upload | 2: download | 3: both
    property int units: cfg.units
    property bool autoHide: cfg.autoHide
    property real autoHideThreshold: cfg.autoHideThreshold // kB/s
    property bool hideArrows: cfg.hideArrows
    property string layoutStyle: cfg.layout // "stacked" | "single"
    property bool borderless: Config.options.bar.borderless

    readonly property bool showUp: mode === 1 || mode === 3
    readonly property bool showDown: mode === 2 || mode === 3
    // Same rule as the phone: idle when neither shown direction is above the threshold
    readonly property bool aboveThreshold: (showUp && tx > autoHideThreshold * 1000) || (showDown && rx > autoHideThreshold * 1000)
    readonly property bool shown: mode >= 1 && mode <= 3 && (!autoHide || aboveThreshold)
    readonly property bool twoLines: showUp && showDown && layoutStyle === "stacked"

    visible: shown
    implicitWidth: shown ? pill.implicitWidth : 0
    implicitHeight: Appearance.sizes.baseBarHeight - 8

    Component.onCompleted: if (live) NetworkTraffic.acquire()
    Component.onDestruction: if (live) NetworkTraffic.release()

    // A speed row: arrow, number, unit. The number has a fixed width so the pill does not jitter.
    component SpeedRow: RowLayout {
        id: speedRow
        required property bool up
        required property real speed
        readonly property var parts: NetworkTraffic.format(speed, root.units)
        property real fontSize: Appearance.typescale.labelMedium.size
        spacing: 2

        MaterialSymbol {
            visible: !root.hideArrows
            text: speedRow.up ? "arrow_upward" : "arrow_downward"
            iconSize: speedRow.fontSize + 1
            color: speedRow.speed > 0 ? Appearance.colors.colPrimary : Appearance.colors.colOutline
        }
        StyledText {
            Layout.minimumWidth: numberMetrics.width
            horizontalAlignment: Text.AlignRight
            font.family: Appearance.font.family.numbers
            font.pixelSize: speedRow.fontSize
            font.variableAxes: ({ "wght": 650 })
            color: Appearance.colors.colOnSurface
            text: speedRow.parts.value
        }
        StyledText {
            Layout.minimumWidth: unitMetrics.width
            font.pixelSize: speedRow.fontSize - 1
            color: Appearance.colors.colOnSurfaceVariant
            text: speedRow.parts.unit
        }
        TextMetrics {
            id: numberMetrics
            font.family: Appearance.font.family.numbers
            font.pixelSize: speedRow.fontSize
            font.variableAxes: ({ "wght": 650 })
            text: "888"
        }
        TextMetrics {
            id: unitMetrics
            font.pixelSize: speedRow.fontSize - 1
            text: "MB/s"
        }
    }

    Rectangle {
        id: pill
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: content.implicitWidth + 16
        height: root.implicitHeight
        radius: Appearance.shape.full
        color: root.borderless ? "transparent" : Appearance.colors.colSurfaceContainerHigh

        GridLayout {
            id: content
            anchors.centerIn: parent
            // Stacked: rows under each other; single: side by side
            columns: root.twoLines ? 1 : 2
            rowSpacing: -1
            columnSpacing: 8

            SpeedRow {
                visible: root.showDown
                up: false
                speed: root.rx
                fontSize: root.twoLines ? Appearance.typescale.labelSmall.size : Appearance.typescale.labelLarge.size
            }
            SpeedRow {
                visible: root.showUp
                up: true
                speed: root.tx
                fontSize: root.twoLines ? Appearance.typescale.labelSmall.size : Appearance.typescale.labelLarge.size
            }
        }
    }
}
