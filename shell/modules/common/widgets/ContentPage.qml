import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

StyledFlickable {
    id: root
    property real baseWidth: 800
    property bool forceWidth: false
    // Settings app: what the page was opened with (`openPageWith(name, args)`), a title that replaces
    // the one from the pages list, and header actions [{ icon, tooltip, run: () => {} }]
    property var pageArgs: ({})
    property string pageTitle: ""
    property var headerActions: []
    property real bottomContentPadding: 100
    property real topContentPadding: 0 // Room for a header drawn over the page (settings app)

    default property alias contentData: contentColumn.data

    clip: true
    springOverscroll: Config.options?.appearance?.settingsStyle?.motion ?? true
    contentHeight: contentColumn.implicitHeight + root.topContentPadding + root.bottomContentPadding // Add some padding at the bottom
    implicitWidth: contentColumn.implicitWidth
    
    ColumnLayout {
        id: contentColumn
        // Never wider than the pane it lives in (the settings content pane can be narrower than baseWidth)
        readonly property real fittedWidth: Math.max(280, Math.min(root.baseWidth, root.width - 48))
        width: root.forceWidth ? fittedWidth : Math.max(fittedWidth, implicitWidth)
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            margins: 20
            topMargin: 20 + root.topContentPadding
        }
        spacing: 28
    }

}
