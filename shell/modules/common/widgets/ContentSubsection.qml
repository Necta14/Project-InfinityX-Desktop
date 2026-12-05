import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A titled setting row (Android preference): the title, then its content.
 * When the only content is a value widget (ConfigSelectionArray, ConfigTextField), the whole
 * row is clickable, shows the current value as the summary and opens the widget's dialog.
 * Otherwise the tooltip text is shown as the description above the content.
 */
Item {
    id: root
    property string title: ""
    property string tooltip: ""
    default property alias contentData: sectionContent.data
    readonly property bool isSettingsRow: true
    property var valueChild: null
    readonly property bool hovered: rowMouse.containsMouse
    readonly property bool down: rowMouse.pressed

    Layout.fillWidth: true
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight
    opacity: enabled ? 1 : 0.4

    Component.onCompleted: {
        const kids = sectionContent.children;
        if (kids.length === 1 && kids[0].isValueWidget === true) {
            const child = kids[0];
            child.embedded = true;
            child.title = Qt.binding(() => root.title);
            root.valueChild = child;
        }
    }

    ColumnLayout {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        spacing: 2

        // Padding inside the section's card segment
        Item { implicitHeight: 12 }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            visible: root.title && root.title.length > 0
            text: root.title
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodyLarge.size
            color: Appearance.colors.colOnSurface
        }
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            visible: root.valueChild === null && root.tooltip && root.tooltip.length > 0
            text: root.tooltip
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
        ColumnLayout {
            id: sectionContent
            Layout.fillWidth: true
            Layout.leftMargin: root.valueChild !== null ? 20 : 0
            Layout.rightMargin: root.valueChild !== null ? 20 : 0
            spacing: 2
        }

        Item { implicitHeight: 12 }
    }

    // Whole-row click target for value rows
    MouseArea {
        id: rowMouse
        anchors.fill: parent
        visible: root.valueChild !== null
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.valueChild.activate()

        StyledToolTip {
            extraVisibleCondition: false
            alternativeVisibleCondition: rowMouse.containsMouse && root.tooltip.length > 0
            text: root.tooltip
        }
    }
}
