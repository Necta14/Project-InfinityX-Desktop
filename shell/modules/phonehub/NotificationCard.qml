import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One phone notification: app avatar, title, text, inline reply and dismiss
Rectangle {
    id: root
    required property var hub
    required property string appName
    required property string title
    required property string notitext
    required property string appIcon
    required property bool repliable
    required property bool dismissable
    property var dbusInterface: null
    property bool first: false
    property bool last: false
    property bool replying: false

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 28
    color: Appearance.colors.colSegmentFill
    topLeftRadius: first ? 24 : 6
    topRightRadius: first ? 24 : 6
    bottomLeftRadius: last ? 24 : 6
    bottomRightRadius: last ? 24 : 6

    // Stable pastel tone per app, so the same app always gets the same avatar color
    readonly property var avatarColors: [Appearance.colors.colPrimaryContainer, Appearance.colors.colTertiaryContainer, Appearance.colors.colSecondaryContainer]
    readonly property var avatarOnColors: [Appearance.colors.colOnPrimaryContainer, Appearance.colors.colOnTertiaryContainer, Appearance.colors.colOnSecondaryContainer]
    readonly property int tone: {
        let h = 0;
        for (let i = 0; i < appName.length; i++)
            h = (h * 31 + appName.charCodeAt(i)) % 997;
        return h % 3;
    }

    ColumnLayout {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 14
        }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 44
                implicitHeight: 44
                radius: 22
                color: root.avatarColors[root.tone]
                clip: true
                Image {
                    id: iconImage
                    anchors.fill: parent
                    anchors.margins: 6
                    visible: status === Image.Ready
                    source: root.appIcon !== "" ? (root.appIcon.startsWith("/") ? `file://${root.appIcon}` : root.appIcon) : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    sourceSize.width: 64
                    sourceSize.height: 64
                }
                StyledText {
                    anchors.centerIn: parent
                    visible: !iconImage.visible
                    text: root.appName.length > 0 ? root.appName[0].toUpperCase() : "?"
                    color: root.avatarOnColors[root.tone]
                    font.pixelSize: Appearance.typescale.titleMedium.size
                    font.weight: Font.DemiBold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StyledText {
                    Layout.fillWidth: true
                    text: root.appName
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelMedium.size
                    font.weight: Appearance.typescale.labelMedium.weight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.title
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.titleSmall.size
                    font.weight: Appearance.typescale.titleSmall.weight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.notitext
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                }
            }

            M3IconButton {
                Layout.alignment: Qt.AlignTop
                visible: root.repliable && !root.replying
                size: 36
                variant: "tonal"
                iconName: "reply"
                onClicked: {
                    root.replying = true;
                    replyField.forceActiveFocus();
                }
            }
            M3IconButton {
                Layout.alignment: Qt.AlignTop
                visible: root.dismissable
                size: 36
                variant: "standard"
                iconName: "close"
                onClicked: root.hub.dismiss(root.dbusInterface)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 58
            visible: root.replying
            spacing: 8
            MaterialTextField {
                id: replyField
                Layout.fillWidth: true
                placeholderText: Translation.tr("Reply to %1").arg(root.title !== "" ? root.title : root.appName)
                onAccepted: sendButton.clicked()
                Keys.onEscapePressed: root.replying = false
            }
            M3IconButton {
                id: sendButton
                size: 40
                shape: "square"
                variant: "filled"
                iconName: "send"
                enabled: replyField.text.trim() !== ""
                onClicked: {
                    root.hub.replyTo(root.dbusInterface, replyField.text.trim());
                    replyField.text = "";
                    root.replying = false;
                }
            }
        }
    }
}
