import QtQuick
import Quickshell
import qs.modules.ii.sidebarRight.quickToggles.androidStyle

/**
 * One row of Quick Settings tiles (exact cell widths, no bounce), used by AndroidQuickPanel.
 */
Row {
    id: root
    required property var rowData
    required property var panel // The AndroidQuickPanel, for the dialog signals
    property real cellWidth: 96
    property real cellHeight: 64

    Repeater {
        model: ScriptModel {
            values: root.rowData
            objectProp: "type"
        }
        delegate: AndroidToggleDelegateChooser {
            startingIndex: 0
            baseCellWidth: root.cellWidth
            baseCellHeight: root.cellHeight
            spacing: root.spacing
            onOpenAudioOutputDialog: root.panel.openAudioOutputDialog()
            onOpenAudioInputDialog: root.panel.openAudioInputDialog()
            onOpenBluetoothDialog: root.panel.openBluetoothDialog()
            onOpenNightLightDialog: root.panel.openNightLightDialog()
            onOpenWifiDialog: root.panel.openWifiDialog()
        }
    }
}
