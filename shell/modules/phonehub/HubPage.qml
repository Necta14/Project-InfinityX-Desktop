import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Scrollable page body, centered and width-limited like the Settings app
StyledFlickable {
    id: root
    required property var hub
    property var adb: null // AdbBridge, used by the Apps page
    default property alias content: column.data
    property real maxWidth: 760

    clip: true
    contentHeight: column.implicitHeight + 48
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: column
        x: Math.max(24, (root.width - width) / 2)
        y: 8
        width: Math.min(root.width - 48, root.maxWidth)
        spacing: 24
    }
}
