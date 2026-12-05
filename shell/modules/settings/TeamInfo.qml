import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * "About Team" of the Infinity Suite, in the layout of the phone's page: the logo, a pill
 * header, one gradient card per credit and a card with links. This desktop is an unofficial
 * project, so the cards credit the projects it stands on.
 */
ContentPage {
    id: page
    forceWidth: true

    // A credit card: gradient fill (top-left to bottom-right), a round badge, name and role
    component CreditCard: Item {
        id: card
        property string name: ""
        property string role: ""
        property string icon: "person"
        property string url: ""
        property color from: Appearance.colors.colPrimary
        property color to: Appearance.colors.colTertiary
        property color onColor: Appearance.m3colors.m3onPrimary

        Layout.fillWidth: true
        implicitHeight: 88
        scale: cardMouse.pressed ? 0.985 : 1
        Behavior on scale {
            animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0
                    y1: 0
                    x2: card.width
                    y2: card.height
                    GradientStop { position: 0; color: card.from }
                    GradientStop { position: 1; color: card.to }
                }
                PathRectangle {
                    width: card.width
                    height: card.height
                    radius: Appearance.shape.large
                }
            }
        }
        RowLayout {
            anchors {
                fill: parent
                leftMargin: 16
                rightMargin: 16
            }
            spacing: 16
            Rectangle {
                implicitWidth: 56
                implicitHeight: 56
                radius: Appearance.shape.full
                color: ColorUtils.transparentize(card.onColor, 0.82)
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: card.icon
                    iconSize: 30
                    fill: 1
                    color: card.onColor
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                StyledText {
                    Layout.fillWidth: true
                    text: card.name
                    elide: Text.ElideRight
                    font.family: Appearance.font.family.title
                    font.pixelSize: 16
                    font.variableAxes: ({ "wght": 700, "wdth": 100 })
                    color: card.onColor
                }
                StyledText {
                    Layout.fillWidth: true
                    text: card.role
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.pixelSize: 14
                    color: card.onColor
                }
            }
            MaterialSymbol {
                visible: card.url.length > 0
                text: "open_in_new"
                iconSize: 20
                color: card.onColor
            }
        }
        MouseArea {
            id: cardMouse
            anchors.fill: parent
            enabled: card.url.length > 0
            cursorShape: Qt.PointingHandCursor
            onClicked: Qt.openUrlExternally(card.url)
        }
    }

    // A white pill button of the links card
    component LinkButton: RippleButton {
        id: link
        property string symbol: ""
        property string label: ""
        property string url: ""
        Layout.fillWidth: true
        implicitHeight: 56
        buttonRadius: Appearance.shape.extraLarge
        colBackground: Appearance.m3colors.m3onPrimary
        colBackgroundHover: ColorUtils.mix(Appearance.m3colors.m3onPrimary, Appearance.colors.colPrimary, 0.92)
        colRipple: ColorUtils.mix(Appearance.m3colors.m3onPrimary, Appearance.colors.colPrimary, 0.8)
        onClicked: Qt.openUrlExternally(link.url)
        contentItem: RowLayout {
            anchors {
                fill: parent
                leftMargin: 16
                rightMargin: 16
            }
            spacing: 12
            MaterialSymbol {
                text: link.symbol
                iconSize: 24
                color: Appearance.colors.colPrimary
            }
            StyledText {
                Layout.fillWidth: true
                text: link.label
                elide: Text.ElideRight
                font.family: Appearance.font.family.title
                font.pixelSize: 16
                font.variableAxes: ({ "wght": 700, "wdth": 100 })
                color: Appearance.colors.colPrimary
            }
        }
    }

    // Logo
    Item {
        Layout.fillWidth: true
        implicitHeight: 140
        CustomIcon {
            id: logo
            anchors.centerIn: parent
            width: 132
            height: 132
            source: "infinity-symbolic"
            colorize: true
            color: Appearance.colors.colPrimary
            scale: logoMouse.pressed ? 0.9 : 1
            Behavior on scale {
                animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
            }
        }
        MouseArea {
            id: logoMouse
            anchors.fill: logo
            cursorShape: Qt.PointingHandCursor
            onClicked: Qt.openUrlExternally("https://projectinfinity-x.com")
        }
    }

    // Header pill
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: headerColumn.implicitHeight + 32
        radius: Appearance.shape.full
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colPrimary
        ColumnLayout {
            id: headerColumn
            anchors.centerIn: parent
            width: parent.width - 64
            spacing: 4
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("About Team")
                font.family: Appearance.font.family.title
                font.pixelSize: 22
                font.variableAxes: ({ "wght": 700, "wdth": 100 })
                color: Appearance.colors.colOnSurface
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: Translation.tr("An unofficial desktop in the style of Project Infinity X, standing on these projects")
                font.pixelSize: 14
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 12

        CreditCard {
            name: "Project Infinity X"
            role: Translation.tr("The ROM and the visual identity this desktop follows")
            icon: "all_inclusive"
            url: "https://projectinfinity-x.com"
        }
        CreditCard {
            name: "end-4 / illogical-impulse"
            role: Translation.tr("The Quickshell shell this desktop is a fork of (GPL-3.0)")
            icon: "fork_right"
            url: "https://github.com/end-4/dots-hyprland"
            from: Appearance.colors.colSecondary
            to: Appearance.colors.colPrimary
            onColor: Appearance.m3colors.m3onSecondary
        }
        CreditCard {
            name: "Quickshell & Hyprland"
            role: Translation.tr("The toolkit the shell is written with and the compositor it runs on")
            icon: "layers"
            url: "https://quickshell.org"
            from: Appearance.colors.colTertiary
            to: Appearance.colors.colSecondary
            onColor: Appearance.m3colors.m3onTertiary
        }
    }

    // Links card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: linksColumn.implicitHeight + 40
        radius: Appearance.shape.large
        color: Appearance.colors.colPrimary

        ColumnLayout {
            id: linksColumn
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                margins: 20
            }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                spacing: 16
                MaterialSymbol {
                    text: "favorite"
                    iconSize: 44
                    fill: 1
                    color: Appearance.m3colors.m3onPrimary
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("Loved the desktop?")
                        font.family: Appearance.font.family.title
                        font.pixelSize: 20
                        font.variableAxes: ({ "wght": 700, "wdth": 100 })
                        color: Appearance.m3colors.m3onPrimary
                    }
                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: Translation.tr("Have a look at the projects that made it possible.")
                        font.pixelSize: 14
                        color: ColorUtils.transparentize(Appearance.m3colors.m3onPrimary, 0.12)
                    }
                }
            }
            LinkButton {
                symbol: "public"
                label: Translation.tr("Project Infinity X website")
                url: "https://projectinfinity-x.com"
            }
            LinkButton {
                symbol: "code"
                label: Translation.tr("Project Infinity X on GitHub")
                url: "https://github.com/ProjectInfinity-X"
            }
            LinkButton {
                symbol: "code_blocks"
                label: Translation.tr("illogical-impulse on GitHub")
                url: "https://github.com/end-4/dots-hyprland"
            }
        }
    }
}
