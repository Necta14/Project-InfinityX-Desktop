import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Featured carousel on top of the store (the phone's FeaturedCarousel): up to six themes, one
 * card at a time, advancing every 5 s and pausing while the pointer is over it.
 */
ColumnLayout {
    id: root
    property var themes: []
    signal themeClicked(var theme)

    Layout.fillWidth: true
    spacing: 12
    visible: themes.length > 0

    // The phone's 200 dp card on a 360 dp screen, scaled to the width of the pane
    readonly property real cardHeight: Math.max(160, Math.min(260, width * 0.4))

    SwipeView {
        id: pager
        Layout.fillWidth: true
        Layout.preferredHeight: root.cardHeight
        clip: true
        interactive: root.themes.length > 1

        Repeater {
            model: root.themes
            delegate: Item {
                id: page
                required property var modelData
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Appearance.shape.extraLarge
                    color: Appearance.colors.colPrimaryContainer
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Appearance.colors.colPrimaryContainer }
                            GradientStop { position: 0.5; color: Appearance.colors.colTertiaryContainer }
                            GradientStop { position: 1; color: Appearance.colors.colSecondaryContainer }
                        }
                    }
                    Image {
                        anchors.fill: parent
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(1000, 0)
                        source: (page.modelData.previews ?? []).length > 0 ? page.modelData.previews[0] : ""
                    }
                    // Scrim for the white text, as in the phone's design
                    Rectangle {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                        }
                        height: caption.implicitHeight + 28
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
                            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.6) }
                        }
                    }
                    ColumnLayout {
                        id: caption
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                            leftMargin: 16
                            rightMargin: 16
                            bottomMargin: 12
                        }
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: page.modelData.name
                            font.family: Appearance.font.family.title
                            font.pixelSize: Appearance.typescale.titleLarge.size
                            color: "white"
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: page.modelData.author
                            font.pixelSize: Appearance.typescale.bodySmall.size
                            color: Qt.rgba(1, 1, 1, 0.85)
                            elide: Text.ElideRight
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.themeClicked(page.modelData)
                    }
                }
            }
        }
    }

    Row {
        Layout.alignment: Qt.AlignHCenter
        visible: root.themes.length > 1
        spacing: 6
        Repeater {
            model: root.themes.length
            delegate: Rectangle {
                required property int index
                readonly property bool selected: index === pager.currentIndex
                width: selected ? 8 : 6
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: selected ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
            }
        }
    }

    HoverHandler {
        id: hover
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.visible && root.themes.length > 1 && !hover.hovered && !pager.moving
        onTriggered: pager.currentIndex = (pager.currentIndex + 1) % root.themes.length
    }
}
