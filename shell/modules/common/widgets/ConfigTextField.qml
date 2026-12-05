import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Text setting in the Android style: the row shows the current text and opens a dialog
 * to edit it. Drop-in for MaterialTextArea on settings pages (`text`, `placeholderText`).
 * Inside a ContentSubsection it only shows the value; on its own, `placeholderText` is the title.
 */
Item {
    id: root
    property string text: ""
    property string placeholderText: ""
    property string title: "" // Dialog title; a parent ContentSubsection fills it in
    property var wrapMode // Accepted for compatibility with MaterialTextArea
    property bool embedded: false
    readonly property bool isValueWidget: true
    readonly property bool isSettingsRow: true
    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool down: mouseArea.pressed

    function activate() {
        editor.text = root.text;
        dialog.open();
        editor.forceActiveFocus();
        editor.cursorPosition = editor.text.length;
    }

    Layout.fillWidth: true
    implicitWidth: 200
    implicitHeight: embedded ? valueText.implicitHeight : Math.max(Appearance.sizes.settingsRowTwoLine, column.implicitHeight + 28)
    opacity: enabled ? 1 : 0.4

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: !root.embedded
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activate()
    }

    ColumnLayout {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: root.embedded ? 0 : 20
            rightMargin: root.embedded ? 0 : 20
        }
        spacing: 0
        StyledText {
            Layout.fillWidth: true
            visible: !root.embedded
            text: root.placeholderText
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodyLarge.size
            color: Appearance.colors.colOnSurface
        }
        StyledText {
            id: valueText
            Layout.fillWidth: true
            text: root.text.length > 0 ? root.text.replace(/\s*\n\s*/g, " ") : Translation.tr("Not set")
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    SettingsDialog {
        id: dialog
        title: root.title.length > 0 ? root.title : root.placeholderText
        onAccepted: root.text = editor.text

        MaterialTextArea {
            id: editor
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            placeholderText: root.title.length > 0 ? root.placeholderText : ""
            wrapMode: TextEdit.Wrap
        }
    }
}
