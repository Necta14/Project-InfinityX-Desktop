import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * "See all": themes in a grid of three columns, square preview with name and author below.
 */
GridLayout {
    id: root
    property var themes: []
    signal themeClicked(var theme)

    Layout.fillWidth: true
    columns: 3
    columnSpacing: 12
    rowSpacing: 12

    Repeater {
        model: root.themes
        delegate: Item {
            id: card
            required property var modelData
            readonly property string installState: ThemeStore.stateOf(modelData.id)
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: cardColumn.implicitHeight

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.themeClicked(card.modelData)
            }
            ColumnLayout {
                id: cardColumn
                anchors {
                    left: parent.left
                    right: parent.right
                }
                spacing: 8
                ThemeThumb {
                    Layout.fillWidth: true
                    implicitHeight: width
                    radius: Appearance.shape.large
                    iconSize: 40
                    theme: card.modelData
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: card.modelData.name
                    font.pixelSize: Appearance.typescale.titleSmall.size
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnSurface
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.topMargin: -8
                    text: card.installState === "applied" ? Translation.tr("Applied")
                        : card.installState === "installed" || card.installState === "update" ? Translation.tr("Installed") : card.modelData.author
                    font.pixelSize: Appearance.typescale.bodySmall.size
                    color: Appearance.colors.colOnSurfaceVariant
                    elide: Text.ElideRight
                }
            }
        }
    }
}
