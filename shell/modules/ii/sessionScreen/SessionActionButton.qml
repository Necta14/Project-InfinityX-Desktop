import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: button

    property string buttonIcon
    property string buttonText
    property bool keyboardDown: false
    property bool danger: false // Power off: error container accent
    property real size: 112

    // M3 Expressive: square (28px) at rest, morphs to a circle when focused or pressed
    buttonRadius: (button.focus || button.down) ? size / 2 : Appearance.shape.extraLarge
    colBackground: button.keyboardDown ? (danger ? Appearance.colors.colErrorContainerActive : Appearance.colors.colPrimaryActive) :
        button.focus ? (danger ? Appearance.colors.colError : Appearance.colors.colPrimary) :
        (danger ? Appearance.colors.colErrorContainer : Appearance.colors.colSurfaceContainerHigh)
    colBackgroundHover: danger ? Appearance.colors.colError : Appearance.colors.colPrimary
    colRipple: danger ? Appearance.colors.colErrorActive : Appearance.colors.colPrimaryActive
    readonly property bool emphasized: button.down || button.keyboardDown || button.focus || button.hovered
    property color colText: emphasized ? (danger ? Appearance.m3colors.m3onError : Appearance.m3colors.m3onPrimary)
        : (danger ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnSurface)

    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
    background.implicitHeight: size
    background.implicitWidth: size

    Behavior on buttonRadius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = true
            button.clicked()
            event.accepted = true;
        }
    }
    Keys.onReleased: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = false
            event.accepted = true;
        }
    }

    contentItem: Item {
        Column {
            anchors.centerIn: parent
            spacing: 6
            MaterialSymbol {
                id: icon
                anchors.horizontalCenter: parent.horizontalCenter
                color: button.colText
                iconSize: 40
                fill: button.emphasized ? 1 : 0
                text: buttonIcon
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: button.buttonText
                color: button.colText
                font.pixelSize: Appearance.typescale.labelLarge.size
                font.weight: Font.Medium
            }
        }
    }

    StyledToolTip {
        text: buttonText
    }

}
