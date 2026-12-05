import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * The custom clock styles (see LockClockStyles for the catalog), drawn once here and used by the
 * lock screen, the desktop widget (both through ClockFace) and the settings preview/picker.
 * Fonts are only the configured Appearance.font.family.* ones. On the lock screen colors come
 * from Appearance (the wallpaper-independent "fixed" roles, like AndroidClock) and accent color,
 * two-tone and size from the Android clock's Config.options.lock.clock. On the desktop the clock
 * sits straight on the wallpaper (`adaptive`): the text color is passed in (`plainColor`) and the
 * accents are moved towards light or dark until they contrast with `backdrop`; `cfg` then points
 * at Config.options.background.widgets.clock.custom and `sizeFactor` carries the smaller desktop size.
 */
Item {
    id: root

    property string styleId: "tallstack"
    // Scales everything; the picker's thumbnails draw the clock smaller than the real one
    property real sizeFactor: 1
    property var textHorizontalAlignment: Text.AlignHCenter // Unused: styles lay themselves out

    property var cfg: Config.options.lock.clock // color, twoTone, size
    // Desktop: sits on the wallpaper instead of the lock screen's dimmed/blurred one
    property bool adaptive: false
    property color backdrop: "transparent" // What the clock sits on (the wallpaper tone), when adaptive
    property color plainColor: Appearance.m3colors.m3onSurface
    property color softColor: Appearance.m3colors.m3onSurfaceVariant
    readonly property real sf: Math.max(0.4, Math.min(2.5, cfg?.size ?? 1)) * sizeFactor
    readonly property bool twoTone: cfg?.twoTone ?? true

    // Shifts a fixed-role color until it can be read on the backdrop (large text: ratio 3)
    function adapt(color) {
        return adaptive ? ColorUtils.readableOn(color, backdrop, 3, 0.78, 0.3) : color;
    }
    readonly property bool onDark: !adaptive || ColorUtils.contrastRatio("white", backdrop) >= ColorUtils.contrastRatio("black", backdrop)
    function accent(role) {
        switch (role) {
        case "secondary": return adapt(Appearance.m3colors.m3secondaryFixed);
        case "tertiary": return adapt(Appearance.m3colors.m3tertiaryFixed);
        case "neutral": return plainColor;
        default: return adapt(Appearance.m3colors.m3primaryFixed);
        }
    }
    // Text color that stays readable on top of a given fill
    function onFill(fill) {
        const dark = Appearance.m3colors.m3onPrimaryFixed;
        const light = Appearance.m3colors.m3primaryFixed;
        return ColorUtils.contrastRatio(dark, fill) >= ColorUtils.contrastRatio(light, fill) ? dark : light;
    }
    readonly property color colHours: accent(cfg?.color ?? "primary")
    readonly property color colMinutes: twoTone ? adapt(cfg?.color === "tertiary" ? Appearance.m3colors.m3primaryFixedDim : Appearance.m3colors.m3tertiaryFixedDim) : colHours
    readonly property color colPlain: plainColor
    readonly property color colSoft: softColor
    readonly property color colPill: adaptive ? ColorUtils.transparentize(plainColor, 0.86) : Appearance.m3colors.m3surfaceContainerHighest

    readonly property var timeParts: {
        const t = DateTime.time.replace(/\s?(AM|PM|am|pm)$/, "");
        const parts = t.split(/[:.]/);
        return { hours: parts[0] ?? "", minutes: parts[1] ?? "" };
    }
    readonly property string hours: timeParts.hours
    readonly property string minutes: timeParts.minutes
    // Day before month except in English ("5 decembrie" / "December 5")
    readonly property string monthFormat: Qt.locale().name.startsWith("en") ? "MMMM d" : "d MMMM"
    function capitalized(text) {
        return text.length > 0 ? text.charAt(0).toUpperCase() + text.slice(1) : text;
    }
    readonly property string weekday: capitalized(Qt.locale().toString(DateTime.clock.date, "dddd"))
    readonly property string dayMonth: capitalized(Qt.locale().toString(DateTime.clock.date, monthFormat))
    readonly property string fullDate: `${weekday}, ${dayMonth}`

    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight

    Loader {
        id: loader
        anchors.centerIn: parent
        sourceComponent: {
            switch (root.styleId) {
            case "thinleft": return thinLeft;
            case "overlap": return overlap;
            case "outline": return outline;
            case "datefirst": return dateFirst;
            case "capsules": return capsules;
            case "compact": return compact;
            case "seconds": return withSeconds;
            default: return tallStack;
            }
        }
    }

    // Digits in the variable font: weight / width / roundness axes
    component Digits: Text {
        property int wght: 700
        property int wdth: 100
        property int rond: 100
        renderType: Text.NativeRendering
        font {
            family: Appearance.font.family.numbers
            pixelSize: 100
            variableAxes: ({ "wght": wght, "wdth": wdth, "ROND": rond })
            hintingPreference: Font.PreferNoHinting
        }
        style: root.onDark ? Text.Raised : Text.Normal
        styleColor: Qt.rgba(0, 0, 0, 0.14)
    }

    // Small text lines (weekday, date); pixelSize is passed already scaled
    component Label: Text {
        property int wght: 500
        renderType: Text.NativeRendering
        color: root.colPlain
        font {
            family: Appearance.font.family.main
            pixelSize: 24 * root.sf
            variableAxes: ({ "wght": wght, "wdth": 100 })
        }
        style: root.onDark ? Text.Raised : Text.Normal
        styleColor: Qt.rgba(0, 0, 0, 0.2)
    }

    // 1. Two rows of huge condensed digits: hours tinted, minutes plain, date in capitals
    Component {
        id: tallStack
        ColumnLayout {
            spacing: 0
            Digits {
                Layout.alignment: Qt.AlignHCenter
                text: root.hours
                color: root.colHours
                wght: 820
                wdth: 30
                rond: 0
                font.pixelSize: 250 * root.sf
            }
            Digits {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: -font.pixelSize * 0.34
                text: root.minutes
                color: root.colPlain
                wght: 820
                wdth: 30
                rond: 0
                font.pixelSize: 250 * root.sf
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: -font.pixelSize * 0.1
                text: root.fullDate.toUpperCase()
                wght: 700
                font.pixelSize: 26 * root.sf
                font.letterSpacing: 3 * root.sf
            }
        }
    }

    // 2. Slim left-aligned clock, weekday and date below with an accent bar
    Component {
        id: thinLeft
        ColumnLayout {
            spacing: 6 * root.sf
            Digits {
                text: `${root.hours}:${root.minutes}`
                color: root.colPlain
                wght: 160
                font.pixelSize: 210 * root.sf
            }
            RowLayout {
                spacing: 20 * root.sf
                Layout.leftMargin: 10 * root.sf
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: 7 * root.sf
                    radius: width / 2
                    color: root.colHours
                }
                ColumnLayout {
                    spacing: 0
                    Label {
                        text: root.weekday
                        wght: 700
                        font.pixelSize: 46 * root.sf
                    }
                    Label {
                        text: root.dayMonth
                        wght: 400
                        color: root.colSoft
                        font.pixelSize: 34 * root.sf
                    }
                }
            }
        }
    }

    // 3. Thick two-tone digits, minutes overlapping the hours
    Component {
        id: overlap
        Item {
            implicitWidth: Math.max(hoursText.implicitWidth, minutesText.x + minutesText.implicitWidth)
            implicitHeight: Math.max(hoursText.implicitHeight, minutesText.y + minutesText.implicitHeight) * 0.9
            Digits {
                id: hoursText
                text: root.hours
                color: root.colHours
                wght: 980
                font.pixelSize: 300 * root.sf
            }
            Digits {
                id: minutesText
                x: hoursText.implicitWidth * 0.5
                y: hoursText.implicitHeight * 0.46
                text: root.minutes
                color: root.colMinutes
                opacity: 0.94
                wght: 980
                font.pixelSize: 300 * root.sf
                styleColor: Qt.rgba(0, 0, 0, 0.3)
            }
        }
    }

    // 4. Hollow digits: a ring (the digits copied around a circle) with the digits cut out of it.
    // Needs layer.enabled on both the ring and the cut-out so MultiEffect can use them as masks.
    Component {
        id: outline
        ColumnLayout {
            spacing: 6 * root.sf
            Item {
                id: hollow
                readonly property real pad: 10 * root.sf
                readonly property real ringRadius: Math.max(3, 6 * root.sf)
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: probe.implicitWidth + pad * 2
                implicitHeight: probe.implicitHeight + pad * 2

                Digits {
                    id: probe
                    visible: false
                    text: `${root.hours}:${root.minutes}`
                    wght: 900
                    font.pixelSize: 250 * root.sf
                }
                Item {
                    id: ring
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    Repeater {
                        model: 12
                        delegate: Digits {
                            required property int index
                            x: hollow.pad + Math.cos(index * Math.PI / 6) * hollow.ringRadius
                            y: hollow.pad + Math.sin(index * Math.PI / 6) * hollow.ringRadius
                            text: probe.text
                            color: root.colHours
                            style: Text.Normal
                            wght: probe.wght
                            font.pixelSize: probe.font.pixelSize
                        }
                    }
                }
                Item {
                    id: knockout
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    Digits {
                        x: hollow.pad
                        y: hollow.pad
                        text: probe.text
                        color: "white"
                        style: Text.Normal
                        wght: probe.wght
                        font.pixelSize: probe.font.pixelSize
                    }
                }
                MultiEffect {
                    anchors.fill: parent
                    source: ring
                    maskEnabled: true
                    maskInverted: true
                    maskSource: knockout
                }
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: -30 * root.sf
                text: root.fullDate
                wght: 600
                font.pixelSize: 34 * root.sf
            }
        }
    }

    // 5. Small clock in a pill on top, big weekday and date below
    Component {
        id: dateFirst
        ColumnLayout {
            spacing: 4 * root.sf
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: pillText.implicitWidth + 56 * root.sf
                implicitHeight: pillText.implicitHeight + 8 * root.sf
                radius: height / 2
                color: root.colHours
                Digits {
                    id: pillText
                    anchors.centerIn: parent
                    text: `${root.hours}:${root.minutes}`
                    color: root.onFill(root.colHours)
                    style: Text.Normal
                    wght: 700
                    font.pixelSize: 60 * root.sf
                }
            }
            Digits {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6 * root.sf
                text: root.weekday
                color: root.colPlain
                wght: 820
                wdth: 85
                font.pixelSize: 150 * root.sf
            }
            Digits {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: -14 * root.sf
                text: root.dayMonth
                color: root.colMinutes
                wght: 520
                font.pixelSize: 68 * root.sf
            }
        }
    }

    // 6. Hours and minutes in two rounded tiles, date in a pill
    Component {
        id: capsules
        ColumnLayout {
            spacing: 18 * root.sf
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 16 * root.sf
                Tile {
                    value: root.hours
                    fill: root.colHours
                }
                Tile {
                    value: root.minutes
                    fill: root.colMinutes
                }
            }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: dateText.implicitWidth + 44 * root.sf
                implicitHeight: dateText.implicitHeight + 14 * root.sf
                radius: height / 2
                color: root.colPill
                Label {
                    id: dateText
                    anchors.centerIn: parent
                    text: root.fullDate
                    style: Text.Normal
                    font.pixelSize: 28 * root.sf
                }
            }
        }
    }

    // 7. Desktop: small one-line clock with the weekday and date beside it
    Component {
        id: compact
        RowLayout {
            spacing: 24 * root.sf
            Digits {
                text: `${root.hours}:${root.minutes}`
                color: root.colPlain
                wght: 600
                font.pixelSize: 130 * root.sf
            }
            Rectangle {
                Layout.preferredHeight: 92 * root.sf
                implicitWidth: Math.max(2, 6 * root.sf)
                radius: width / 2
                color: root.colHours
            }
            ColumnLayout {
                spacing: 0
                Label {
                    text: root.weekday
                    wght: 700
                    font.pixelSize: 46 * root.sf
                }
                Label {
                    text: root.dayMonth
                    wght: 400
                    color: root.colSoft
                    font.pixelSize: 36 * root.sf
                }
            }
        }
    }

    // 8. Desktop: light digits with a live seconds counter, the date below
    Component {
        id: withSeconds
        ColumnLayout {
            spacing: 2 * root.sf
            SystemClock {
                id: secondsClock
                precision: SystemClock.Seconds
                enabled: root.visible
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4 * root.sf
                Digits {
                    text: `${root.hours}:${root.minutes}`
                    color: root.colPlain
                    wght: 300
                    font.pixelSize: 200 * root.sf
                }
                Digits {
                    // Fixed width: the seconds do not make the clock wobble
                    Layout.preferredWidth: secondsProbe.implicitWidth
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 22 * root.sf
                    text: `:${Qt.locale().toString(secondsClock.date, "ss")}`
                    color: root.colHours
                    wght: 600
                    font.pixelSize: 90 * root.sf
                    Digits {
                        id: secondsProbe
                        visible: false
                        text: ":00"
                        wght: 600
                        font.pixelSize: 90 * root.sf
                    }
                }
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                text: root.fullDate
                color: root.colSoft
                wght: 500
                font.pixelSize: 32 * root.sf
            }
        }
    }

    component Tile: Rectangle {
        property string value: ""
        property color fill: root.colHours
        implicitWidth: 300 * root.sf
        implicitHeight: 300 * root.sf
        radius: 104 * root.sf
        color: fill
        Digits {
            anchors.centerIn: parent
            text: parent.value
            color: root.onFill(parent.fill)
            style: Text.Normal
            wght: 760
            font.pixelSize: 210 * root.sf
        }
    }
}
