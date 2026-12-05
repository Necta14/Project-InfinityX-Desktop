import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android-style settings dialog: a rounded surface in the middle of the window with a title,
 * free content and optional Cancel / OK buttons. Used by the value rows of the settings pages
 * (single-choice lists, text fields).
 */
Popup {
    id: root
    property string title: ""
    property bool showAccept: true
    property string acceptText: Translation.tr("OK")
    default property alias content: contentColumn.data
    signal accepted()

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(460, (parent?.width ?? 460) - 48)
    modal: true
    focus: true
    dim: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 }
        NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: 200; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 100 }
    }

    background: Rectangle {
        radius: Appearance.shape.extraLarge
        color: Appearance.m3colors.m3surfaceContainerHigh
    }

    contentItem: ColumnLayout {
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            Layout.margins: 24
            Layout.bottomMargin: 12
            visible: root.title.length > 0
            text: root.title
            wrapMode: Text.Wrap
            font.family: Appearance.font.family.title
            font.pixelSize: Appearance.typescale.headlineSmall.size
            color: Appearance.colors.colOnSurface
        }

        StyledFlickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentColumn.implicitHeight, (root.parent?.height ?? 600) * 0.6)
            contentHeight: contentColumn.implicitHeight
            clip: true
            ColumnLayout {
                id: contentColumn
                width: parent.width
                spacing: 0
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.topMargin: 8
            spacing: 8
            Item { Layout.fillWidth: true }
            DialogButton {
                buttonText: Translation.tr("Cancel")
                onClicked: root.close()
            }
            DialogButton {
                visible: root.showAccept
                buttonText: root.acceptText
                onClicked: {
                    root.accepted();
                    root.close();
                }
            }
        }
    }
}
