import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * A section of the store: title with "See all", and a horizontal rail of columns of three
 * theme list items (at most nine themes, like the phone).
 */
ColumnLayout {
    id: root
    property string title: ""
    property var themes: []
    readonly property int limit: 9
    readonly property real columnWidth: 280
    signal themeClicked(var theme)
    signal seeAll()

    Layout.fillWidth: true
    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 16
        StyledText {
            Layout.fillWidth: true
            text: root.title
            font.family: Appearance.font.family.title
            font.pixelSize: Appearance.typescale.titleLarge.size
            color: Appearance.colors.colOnSurface
            elide: Text.ElideRight
        }
        M3Button {
            visible: root.themes.length > root.limit
            variant: "text"
            label: Translation.tr("See all")
            onClicked: root.seeAll()
        }
    }

    Flickable {
        id: rail
        Layout.fillWidth: true
        implicitHeight: 3 * 72 + 8
        contentWidth: railRow.implicitWidth
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick

        Row {
            id: railRow
            spacing: 8
            Repeater {
                model: Math.ceil(Math.min(root.themes.length, root.limit) / 3)
                delegate: Column {
                    id: column
                    required property int index
                    width: root.columnWidth
                    spacing: 0
                    Repeater {
                        model: root.themes.slice(column.index * 3, column.index * 3 + 3)
                        delegate: ThemeListItem {
                            required property var modelData
                            width: root.columnWidth
                            theme: modelData
                            onClicked: root.themeClicked(modelData)
                        }
                    }
                }
            }
        }
    }
}
