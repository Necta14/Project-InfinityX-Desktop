pragma ComponentBehavior: Bound

// Live editor for one theme (wallpaper) profile, shown beside the theme picker carousel.
// Every control writes ThemeProfiles.set(), which applies at once on the wallpaper on screen.

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property string path: ""
    property string title: ""
    signal closeRequested()

    // re-read on every change (revision) so the controls follow the stored profile
    readonly property var profile: { ThemeProfiles.revision; return ThemeProfiles.get(root.path); }
    function setv(key, value) { ThemeProfiles.set(root.path, key, value); }

    radius: Appearance.shape.extraLarge
    color: Appearance.m3colors.m3surfaceContainer
    border.width: 1
    border.color: Appearance.colors.colOutlineVariant
    Behavior on color { ColorAnimation { duration: 300 } }

    // swallow clicks so they don't close the picker
    MouseArea { anchors.fill: parent }

    component SectionTitle: StyledText {
        Layout.topMargin: 10
        font.pixelSize: Appearance.font.pixelSize.small
        font.weight: Font.DemiBold
        color: Appearance.colors.colPrimary
    }

    component Chip: Rectangle {
        id: chip
        property string label: ""
        property string icon: ""
        property bool selected: false
        signal picked()
        implicitHeight: 36
        implicitWidth: chipRow.implicitWidth + 28
        radius: selected ? Appearance.shape.medium : height / 2
        color: selected ? Appearance.colors.colSecondaryContainer : (chipMa.containsMouse ? Appearance.colors.colLayer2Hover : "transparent")
        border.width: selected ? 0 : 1
        border.color: Appearance.colors.colOutlineVariant
        Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial } }
        Behavior on color { ColorAnimation { duration: 160 } }
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 6
            MaterialSymbol {
                visible: chip.icon.length > 0 || chip.selected
                text: chip.selected ? "check" : chip.icon
                iconSize: Appearance.font.pixelSize.normal
                color: chip.selected ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                text: chip.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: chip.selected ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: chipMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.picked()
        }
    }

    component LabeledSlider: ColumnLayout {
        id: ls
        property string label: ""
        property real value: 0
        property real from: 0
        property real to: 1
        property bool percent: true
        property bool invert: false // show 1 - value (transparency shown as opacity)
        signal moved(real v)
        Layout.fillWidth: true
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: ls.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: ls.enabled ? Appearance.colors.colOnLayer1 : Appearance.colors.colOnLayer1Inactive
            }
            StyledText {
                text: Math.round((ls.invert ? 1 - slider.value : slider.value) * 100) + "%"
                font.pixelSize: Appearance.font.pixelSize.small
                font.family: Appearance.font.family.numbers ?? Appearance.font.family.main
                color: Appearance.colors.colOnLayer1Inactive
            }
        }
        StyledSlider {
            id: slider
            Layout.fillWidth: true
            from: ls.from
            to: ls.to
            value: ls.value
            onMoved: ls.moved(slider.value)
        }
    }

    ColumnLayout {
        id: header
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 20
        }
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: Translation.tr("Edit theme")
                    font.family: Appearance.font.family.expressive
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    Layout.fillWidth: true
                    text: ThemeProfiles.busy ? Translation.tr("%1  ·  generating colors…").arg(root.title) : root.title
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnLayer1Inactive
                }
            }
            Chip {
                label: Translation.tr("Default")
                icon: "restart_alt"
                onPicked: ThemeProfiles.reset(root.path)
            }
            M3IconButton {
                iconName: "close"
                size: 36
                variant: "standard"
                onClicked: root.closeRequested()
            }
        }
    }

    StyledFlickable {
        id: flick
        anchors {
            left: parent.left
            right: parent.right
            top: header.bottom
            bottom: parent.bottom
            margins: 20
            topMargin: 6
        }
        clip: true
        contentHeight: body.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: body
            width: flick.width
            spacing: 8

            // ------------------------------------------------ mode
            SectionTitle { text: Translation.tr("Mode") }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { id: "auto", label: Translation.tr("Keep current"), icon: "brightness_auto" },
                        { id: "dark", label: Translation.tr("Dark"), icon: "dark_mode" },
                        { id: "light", label: Translation.tr("Light"), icon: "light_mode" }
                    ]
                    delegate: Chip {
                        required property var modelData
                        label: modelData.label
                        icon: modelData.icon
                        selected: root.profile.mode === modelData.id
                        onPicked: root.setv("mode", modelData.id)
                    }
                }
            }

            // ------------------------------------------------ scheme
            SectionTitle { text: Translation.tr("Color variant") }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ThemeProfiles.schemes
                    delegate: Chip {
                        required property var modelData
                        label: modelData.label
                        selected: root.profile.scheme === modelData.id
                        onPicked: root.setv("scheme", modelData.id)
                    }
                }
            }

            // ------------------------------------------------ accent
            SectionTitle { text: Translation.tr("Accent color") }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: ThemeProfiles.accentPresets
                    delegate: Rectangle {
                        id: sw
                        required property string modelData
                        readonly property bool selected: (root.profile.accent ?? "").toLowerCase() === modelData.toLowerCase()
                        width: 34
                        height: 34
                        radius: selected ? Appearance.shape.medium : width / 2
                        color: modelData.length ? modelData : Appearance.m3colors.m3surfaceContainerHighest
                        border.width: selected ? 3 : 1
                        border.color: selected ? Appearance.colors.colOnLayer1 : Appearance.colors.colOutlineVariant
                        Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial } }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            visible: sw.modelData.length === 0 || sw.selected
                            text: sw.modelData.length === 0 ? "wallpaper" : "check"
                            iconSize: Appearance.font.pixelSize.normal
                            color: sw.modelData.length === 0 ? Appearance.colors.colOnLayer1 : "white"
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setv("accent", sw.modelData)
                        }
                    }
                }
            }
            StyledText {
                text: (root.profile.accent ?? "") ? Translation.tr("Fixed accent %1").arg(root.profile.accent) : Translation.tr("Accent comes from the wallpaper")
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colOnLayer1Inactive
            }

            // ------------------------------------------------ shell transparency
            SectionTitle { text: Translation.tr("Shell transparency") }
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Automatic (from wallpaper)")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnLayer1
                }
                StyledSwitch {
                    checked: root.profile.transparencyAuto
                    onToggled: root.setv("transparencyAuto", checked)
                }
            }
            LabeledSlider {
                enabled: !root.profile.transparencyAuto
                opacity: enabled ? 1 : 0.5
                label: Translation.tr("Background opacity (bar, panels)")
                invert: true
                from: 0
                to: 0.6
                value: root.profile.backgroundTransparency
                onMoved: v => root.setv("backgroundTransparency", v)
            }
            LabeledSlider {
                enabled: !root.profile.transparencyAuto
                opacity: enabled ? 1 : 0.5
                label: Translation.tr("Card opacity")
                invert: true
                from: 0
                to: 0.8
                value: root.profile.contentTransparency
                onMoved: v => root.setv("contentTransparency", v)
            }

            // ------------------------------------------------ terminal
            SectionTitle { text: Translation.tr("Terminal (kitty)") }
            LabeledSlider {
                label: Translation.tr("Background opacity")
                from: 0.2
                to: 1
                value: root.profile.terminalOpacity
                onMoved: v => root.setv("terminalOpacity", v)
            }
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Always dark (even on light themes)")
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnLayer1
                }
                StyledSwitch {
                    checked: root.profile.terminalDark
                    onToggled: root.setv("terminalDark", checked)
                }
            }
            Item { implicitHeight: 6 }
        }
    }
}
