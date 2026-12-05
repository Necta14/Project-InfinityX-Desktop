import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * Inline error for a drive or volume action (busy, permission, ...), dismissible.
 */
Rectangle {
    id: root
    property var message: null // { kind, text }
    signal dismissed()

    visible: message !== null
    implicitHeight: row.implicitHeight + 16
    radius: Appearance.shape.medium
    color: Appearance.colors.colErrorContainer

    RowLayout {
        id: row
        anchors {
            fill: parent
            leftMargin: 12
            rightMargin: 6
            topMargin: 8
            bottomMargin: 8
        }
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignTop
            iconSize: 18
            fill: 1
            text: "error"
            color: Appearance.colors.colOnErrorContainer
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodySmall.size
            color: Appearance.colors.colOnErrorContainer
            text: root.message?.text ?? ""
        }
        RippleButton {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 24
            implicitHeight: 24
            buttonRadius: 12
            colBackground: ColorUtils.transparentize(Appearance.colors.colOnErrorContainer, 1)
            colBackgroundHover: ColorUtils.transparentize(Appearance.colors.colOnErrorContainer, 0.9)
            colRipple: ColorUtils.transparentize(Appearance.colors.colOnErrorContainer, 0.8)
            onClicked: root.dismissed()
            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                iconSize: 16
                text: "close"
                color: Appearance.colors.colOnErrorContainer
            }
        }
    }
}
