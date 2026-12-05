import qs.modules.common.widgets
import qs.modules.common
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

/**
 * Settings row with a switch, in the Android style: title, optional summary, switch on the right.
 * A StyledToolTip declared inside the row is shown as the summary instead of on hover.
 * The row background comes from the parent ContentSection.
 */
RippleButton {
    id: root
    property string buttonIcon
    property real iconSize: 20
    property string summary: ""
    readonly property bool isSettingsRow: true
    readonly property bool showIcon: (Config.options?.appearance?.settingsRowIcons ?? false) && (root.buttonIcon ?? "").length > 0
    property var summaryTip: null
    readonly property string effectiveSummary: root.summary.length > 0 ? root.summary : (root.summaryTip?.text ?? "")

    Layout.fillWidth: true
    implicitHeight: Math.max(root.effectiveSummary.length > 0 ? Appearance.sizes.settingsRowTwoLine : 64, contentItem.implicitHeight + 14 * 2)
    leftPadding: 20
    rightPadding: 20
    font.pixelSize: Appearance.typescale.bodyLarge.size

    // The segment behind the row shows hover/press state
    colBackground: "transparent"
    colBackgroundHover: "transparent"
    rippleEnabled: false

    onClicked: checked = !checked

    Component.onCompleted: {
        const res = root.resources;
        for (let i = 0; i < res.length; i++) {
            const r = res[i];
            if (r && r.extraVisibleCondition !== undefined && r.alternativeVisibleCondition !== undefined) {
                r.extraVisibleCondition = false; // the text is visible as the summary
                root.summaryTip = r;
                break;
            }
        }
    }

    contentItem: RowLayout {
        spacing: 16
        opacity: root.enabled ? 1 : 0.4
        SettingsRowIcon {
            icon: root.showIcon ? root.buttonIcon : ""
            iconSize: root.iconSize
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.text
                font: root.font
                color: Appearance.colors.colOnSurface
                wrapMode: Text.Wrap
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.effectiveSummary.length > 0
                text: root.effectiveSummary
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
        StyledSwitch {
            down: root.down
            Layout.fillWidth: false
            showIcons: true
            checked: root.checked
            onClicked: root.clicked()
        }
    }
}
