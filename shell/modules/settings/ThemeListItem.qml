import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * A theme in a rail or in search results: 56 px thumbnail, name, author, install state
 * (like the phone's store list item).
 */
Item {
    id: root
    property var theme: ({})
    readonly property string installState: ThemeStore.stateOf(theme.id)
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    implicitHeight: 72

    Rectangle {
        anchors.fill: parent
        radius: Appearance.shape.large
        color: mouse.pressed ? Appearance.colors.colSettingsCardActive : root.hovered ? Appearance.colors.colSettingsCardHover : "transparent"
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    RowLayout {
        anchors {
            fill: parent
            leftMargin: 8
            rightMargin: 8
        }
        spacing: 16
        ThemeThumb {
            implicitWidth: 56
            implicitHeight: 56
            radius: Appearance.shape.medium
            theme: root.theme
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.theme.name ?? ""
                font.pixelSize: Appearance.typescale.bodyLarge.size
                font.weight: Font.Medium
                color: Appearance.colors.colOnSurface
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: root.theme.author ?? ""
                font.pixelSize: Appearance.typescale.bodySmall.size
                color: Appearance.colors.colOnSurfaceVariant
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.installState === "applied" ? "✓ " + Translation.tr("Applied")
                    : root.installState === "update" ? Translation.tr("Update available")
                    : root.installState === "installed" ? "✓ " + Translation.tr("Installed")
                    : root.installState === "downloading" || root.installState === "installing" ? Translation.tr("Downloading…") : ""
                font.pixelSize: Appearance.typescale.labelSmall.size
                color: Appearance.colors.colPrimary
                elide: Text.ElideRight
            }
        }
    }
}
