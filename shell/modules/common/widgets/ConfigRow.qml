import QtQuick
import QtQuick.Layouts
import qs.modules.common

/**
 * Groups setting widgets. Setting rows (switches, value rows, sliders) are stacked as
 * separate list items, like an Android settings list; anything else (buttons, custom
 * layouts) stays side by side.
 */
Item {
    id: root
    property bool uniform: false
    property real spacing: 4
    default property alias contentData: grid.data

    // Stack when every child is a settings row
    function isSpacer(item) {
        return item.isSettingsRow === undefined && (item.children ?? []).length === 0 && item.implicitWidth === 0 && item.implicitHeight === 0;
    }
    readonly property bool stacked: {
        const kids = grid.children;
        let rows = 0;
        for (let i = 0; i < kids.length; i++) {
            if (kids[i].isSettingsRow === true) rows++;
            else if (!root.isSpacer(kids[i])) return false;
        }
        return rows > 0;
    }
    // Set by the ContentSection this row sits in; nested rows do not draw segments
    property bool sectionManaged: false
    property bool segmentFirst: false
    property bool segmentLast: false
    readonly property bool drawsOwnSegment: stacked
    readonly property bool drawsSegments: stacked && sectionManaged
    readonly property bool isSettingsRow: stacked

    // Lets the surrounding ContentSection segment reflect hover/press of the row's controls
    readonly property bool hovered: {
        if (root.drawsSegments) return false;
        for (let i = 0; i < grid.children.length; i++)
            if (grid.children[i].hovered) return true;
        return false;
    }
    readonly property bool down: {
        if (root.drawsSegments) return false;
        for (let i = 0; i < grid.children.length; i++)
            if (grid.children[i].down) return true;
        return false;
    }

    readonly property real outerRadius: Appearance.shape.extraLarge
    readonly property real innerRadius: Appearance.shape.extraSmall

    // Stacked rows always span the list, whatever they asked for when they sat side by side
    function fillStackedRows() {
        if (!root.stacked) return;
        root.Layout.fillWidth = true;
        for (let i = 0; i < grid.children.length; i++) {
            const child = grid.children[i];
            if (root.isSpacer(child)) child.visible = false; // spacers only made sense side by side
            else child.Layout.fillWidth = true;
        }
    }
    onStackedChanged: fillStackedRows()
    Component.onCompleted: fillStackedRows()

    Layout.fillWidth: true
    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    // One card segment per stacked row
    Repeater {
        model: root.drawsSegments ? grid.visibleChildren.filter(c => c.width > 0 && c.height > 0) : []
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property int count: grid.visibleChildren.length
            readonly property bool first: index === 0
            readonly property bool last: index === count - 1
            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: modelData.height
            topLeftRadius: first && root.segmentFirst ? root.outerRadius : root.innerRadius
            topRightRadius: topLeftRadius
            bottomLeftRadius: last && root.segmentLast ? root.outerRadius : root.innerRadius
            bottomRightRadius: bottomLeftRadius
            color: (modelData.down ?? false) ? Appearance.colors.colSettingsCardActive
                : (modelData.hovered ?? false) ? Appearance.colors.colSettingsCardHover
                : Appearance.colors.colSettingsCard
            Behavior on color {
                animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
            }
        }
    }

    GridLayout {
        id: grid
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        columns: root.stacked ? 1 : Math.max(1, children.length)
        rowSpacing: 2
        columnSpacing: root.spacing
        uniformCellWidths: root.uniform && !root.stacked
    }
}
