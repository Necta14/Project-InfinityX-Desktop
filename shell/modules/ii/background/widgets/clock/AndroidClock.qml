import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Android 16/17 style lock screen "big clock": oversized hours over minutes in a heavy,
 * rounded variable font, tinted with the wallpaper's fixed accent colors, date above.
 * Options live in Config.options.lock.clock (layout, color, twoTone, size, weight, showDate).
 */
Item {
    id: root
    readonly property var cfg: Config.options.lock.clock
    readonly property real scaleFactor: Math.max(0.4, Math.min(2.5, cfg?.size ?? 1))
    readonly property bool stacked: (cfg?.layout ?? "stacked") === "stacked"
    property var textHorizontalAlignment: Text.AlignHCenter
    // On the desktop the clock sits straight on the wallpaper: the pastel accents are moved
    // towards light or dark until they contrast with `backdrop`, the date takes `dateColor`
    property bool adaptive: false
    property color backdrop: "transparent"
    property color dateColor: Appearance.m3colors.m3onSurface

    function adapt(color) {
        return adaptive ? ColorUtils.readableOn(color, backdrop, 3, 0.78, 0.3) : color;
    }
    function accent(role) {
        switch (role) {
        case "secondary": return adapt(Appearance.m3colors.m3secondaryFixed);
        case "tertiary": return adapt(Appearance.m3colors.m3tertiaryFixed);
        case "neutral": return dateColor;
        default: return adapt(Appearance.m3colors.m3primaryFixed);
        }
    }
    readonly property color colHours: accent(cfg?.color ?? "primary")
    readonly property color colMinutes: (cfg?.twoTone ?? true) ? adapt(cfg?.color === "tertiary" ? Appearance.m3colors.m3primaryFixedDim : Appearance.m3colors.m3tertiaryFixedDim) : colHours

    readonly property var timeParts: {
        const t = DateTime.time.replace(/\s?(AM|PM|am|pm)$/, "");
        const parts = t.split(/[:.]/);
        return { hours: parts[0] ?? "", minutes: parts[1] ?? "" };
    }

    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    component ClockDigits: Text {
        renderType: Text.NativeRendering
        horizontalAlignment: root.textHorizontalAlignment
        font {
            family: Appearance.font.family.numbers
            pixelSize: 168 * root.scaleFactor
            variableAxes: ({
                "wght": root.cfg?.weight ?? 650,
                "wdth": 100,
                "ROND": 100
            })
            hintingPreference: Font.PreferNoHinting
        }
        lineHeight: 0.82
        style: Text.Raised
        styleColor: Qt.rgba(0, 0, 0, 0.12)
    }

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        spacing: 0

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 8 * root.scaleFactor
            visible: root.cfg?.showDate ?? true
            text: DateTime.collapsedCalendarFormat
            font.pixelSize: Appearance.typescale.titleLarge.size * Math.max(0.8, root.scaleFactor)
            font.weight: Font.Medium
            color: root.dateColor
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.15)
        }

        // Stacked: hours over minutes (Android 16/17 default)
        ClockDigits {
            visible: root.stacked
            Layout.alignment: Qt.AlignHCenter
            text: root.timeParts.hours
            color: root.colHours
        }
        ClockDigits {
            visible: root.stacked
            Layout.alignment: Qt.AlignHCenter
            // Tight stack like the Android lock clock (digits nearly touching)
            Layout.topMargin: -font.pixelSize * 0.3
            text: root.timeParts.minutes
            color: root.colMinutes
        }

        // Inline: one line, smaller digits
        Row {
            visible: !root.stacked
            Layout.alignment: Qt.AlignHCenter
            spacing: 0
            ClockDigits {
                text: root.timeParts.hours
                color: root.colHours
                font.pixelSize: 120 * root.scaleFactor
            }
            ClockDigits {
                text: ":"
                color: root.colHours
                font.pixelSize: 120 * root.scaleFactor
            }
            ClockDigits {
                text: root.timeParts.minutes
                color: root.colMinutes
                font.pixelSize: 120 * root.scaleFactor
            }
        }
    }
}
