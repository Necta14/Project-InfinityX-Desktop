import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Full-pill search bar in the Infinity X Settings style (near-black fill, thin outline)
 * with a results dropdown.
 * Results come from modules/settings/searchIndex.json (scripts/settings/gen-search-index.py).
 */
Item {
    id: root
    property var pages: []
    property alias text: input.text
    property string placeholder: Translation.tr("Searching for something?")
    readonly property bool showingResults: input.activeFocus && input.text.length > 0
    signal resultChosen(var entry)

    implicitHeight: Appearance.sizes.searchBarHeight
    z: 10

    property var index: []
    readonly property var prepared: index.map(e => ({
        key: Fuzzy.prepare(`${Translation.tr(e.label)} ${e.label}`),
        entry: e
    }))
    readonly property var results: {
        if (input.text.length === 0) return [];
        return Fuzzy.go(input.text, root.prepared, { key: "key", limit: 8 }).map(r => r.obj.entry);
    }

    FileView {
        path: Quickshell.shellPath("modules/settings/searchIndex.json")
        blockLoading: true
        onLoaded: {
            try {
                root.index = JSON.parse(text());
            } catch (e) {
                console.warn("[Settings] Could not parse searchIndex.json:", e);
            }
        }
    }

    function choose(entry) {
        root.resultChosen(entry);
        input.text = "";
        input.focus = false;
    }

    Rectangle {
        id: bar
        anchors.fill: parent
        radius: Appearance.shape.full
        color: Appearance.m3colors.m3surfaceContainerLowest
        border.width: 1
        border.color: input.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
        Behavior on border.color {
            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
        }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 20
                rightMargin: 8
            }
            spacing: 14

            MaterialSymbol {
                text: "search"
                iconSize: 24
                color: Appearance.colors.colOnSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                StyledTextInput {
                    id: input
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.bodyLarge.size
                    clip: true
                    Keys.onReturnPressed: if (root.results.length > 0) root.choose(root.results[0])
                    Keys.onEscapePressed: {
                        input.text = "";
                        input.focus = false;
                    }
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text.length === 0
                    text: root.placeholder
                    font.pixelSize: Appearance.typescale.bodyLarge.size
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }

            M3IconButton {
                visible: input.text.length > 0
                iconName: "close"
                size: 40
                variant: "standard"
                onClicked: input.text = ""
            }
        }
    }

    // Results dropdown
    Rectangle {
        id: dropdown
        visible: root.showingResults
        anchors {
            top: bar.bottom
            topMargin: 8
            left: bar.left
            right: bar.right
        }
        implicitHeight: resultsColumn.implicitHeight + 16
        radius: Appearance.shape.extraLarge
        color: Appearance.m3colors.m3surfaceContainerHigh
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant

        ColumnLayout {
            id: resultsColumn
            anchors {
                fill: parent
                margins: 8
            }
            spacing: 2

            StyledText {
                visible: root.results.length === 0
                Layout.margins: 16
                text: Translation.tr("No matching settings")
                color: Appearance.colors.colOnSurfaceVariant
            }

            Repeater {
                model: root.results
                delegate: SegmentedRow {
                    required property var modelData
                    required property int index
                    readonly property var page: root.pages[modelData.page] ?? {}
                    segmentFirst: index === 0
                    segmentLast: index === root.results.length - 1
                    colFill: Appearance.colors.colSurfaceContainerHighest
                    colFillHover: Appearance.colors.colSurfaceContainerHighestHover
                    colFillActive: Appearance.colors.colSurfaceContainerHighestActive
                    icon: page.icon ?? "settings"
                    badgeKey: page.key ?? ""
                    badgeHue: page.key ? "" : "grey"
                    title: Translation.tr(modelData.label)
                    subtitle: [page.name, modelData.section ? Translation.tr(modelData.section) : ""].filter(s => s && s.length > 0).join("  ›  ")
                    onClicked: root.choose(modelData)
                }
            }
        }
    }
}
