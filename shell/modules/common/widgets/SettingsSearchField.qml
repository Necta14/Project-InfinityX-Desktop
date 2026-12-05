import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A pill search field for list pages (apps, wallpapers, themes).
 */
Rectangle {
    id: root
    readonly property bool drawsOwnSegment: true
    property alias text: input.text
    property string placeholder: Translation.tr("Search")

    Layout.fillWidth: true
    implicitHeight: 56
    radius: Appearance.shape.full
    color: Appearance.colors.colSettingsCard
    border.width: input.activeFocus ? 2 : 0
    border.color: Appearance.colors.colPrimary

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 20
            rightMargin: 12
        }
        spacing: 12
        MaterialSymbol {
            text: "search"
            iconSize: 24
            color: Appearance.colors.colOnSurfaceVariant
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0
                text: root.placeholder
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: Appearance.colors.colOnSurfaceVariant
            }
            TextInput {
                id: input
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: Appearance.colors.colOnSurface
                selectionColor: Appearance.colors.colSecondaryContainer
                selectedTextColor: Appearance.colors.colOnSecondaryContainer
            }
        }
        RippleButton {
            visible: input.text.length > 0
            implicitWidth: 36
            implicitHeight: 36
            buttonRadius: Appearance.shape.full
            colBackground: "transparent"
            onClicked: input.text = ""
            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: "close"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
    }
}
