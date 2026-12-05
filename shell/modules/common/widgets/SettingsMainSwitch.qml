import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's MainSwitchPreference: the big pill at the top of a page that turns the whole
 * feature on or off ("Use Night Light"). Tonal when on, neutral when off.
 */
Item {
    id: root
    readonly property bool drawsOwnSegment: true
    property string text: ""
    property bool checked: false
    signal toggled(bool checked)

    Layout.fillWidth: true
    implicitHeight: Math.max(72, label.implicitHeight + 32)
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: mouse.pressed ? Appearance.shape.extraLargeIncreased : Appearance.shape.extraLarge
        color: root.checked ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSurfaceContainerHighest
        Behavior on color {
            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
        }
        Behavior on radius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
    RowLayout {
        anchors {
            fill: parent
            leftMargin: 24
            rightMargin: 20
        }
        spacing: 16
        StyledText {
            id: label
            Layout.fillWidth: true
            text: root.text
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.titleMedium.size
            font.variableAxes: ({ "wght": 600, "wdth": 100 })
            color: root.checked ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurface
        }
        StyledSwitch {
            Layout.fillWidth: false
            showIcons: true
            checked: root.checked
            down: mouse.pressed
            onClicked: root.toggled(!root.checked)
        }
    }
}
