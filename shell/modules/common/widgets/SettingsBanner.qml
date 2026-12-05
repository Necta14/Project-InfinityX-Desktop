import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's BannerMessagePreference: a rounded card with an icon, a title, a text and up to
 * two buttons, for something the user should know or do (updates available, low storage).
 * tone: "surface" (default), "primary", "tertiary" or "error".
 */
Rectangle {
    id: root
    readonly property bool drawsOwnSegment: true
    property string icon: "info"
    property string title: ""
    property string text: ""
    property string primaryLabel: ""
    property string secondaryLabel: ""
    property string tone: "surface"
    signal primaryClicked()
    signal secondaryClicked()

    readonly property color onColor: tone === "primary" ? Appearance.colors.colOnPrimaryContainer
        : tone === "tertiary" ? Appearance.colors.colOnTertiaryContainer
        : tone === "error" ? Appearance.colors.colOnErrorContainer
        : Appearance.colors.colOnSurface

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 40
    radius: Appearance.shape.extraLarge
    color: tone === "primary" ? Appearance.colors.colPrimaryContainer
        : tone === "tertiary" ? Appearance.colors.colTertiaryContainer
        : tone === "error" ? Appearance.colors.colErrorContainer
        : Appearance.colors.colSettingsCard

    ColumnLayout {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: 20
        }
        spacing: 8

        MaterialSymbol {
            text: root.icon
            iconSize: 24
            color: root.onColor
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.title.length > 0
            text: root.title
            wrapMode: Text.Wrap
            font.family: Appearance.font.family.title
            font.pixelSize: Appearance.typescale.titleLarge.size
            color: root.onColor
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.text.length > 0
            text: root.text
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: root.onColor
            opacity: 0.85
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            visible: root.primaryLabel.length > 0 || root.secondaryLabel.length > 0
            spacing: 8
            Item { Layout.fillWidth: true }
            M3Button {
                visible: root.secondaryLabel.length > 0
                variant: "text"
                label: root.secondaryLabel
                onClicked: root.secondaryClicked()
            }
            M3Button {
                visible: root.primaryLabel.length > 0
                variant: "filled"
                label: root.primaryLabel
                onClicked: root.primaryClicked()
            }
        }
    }
}
