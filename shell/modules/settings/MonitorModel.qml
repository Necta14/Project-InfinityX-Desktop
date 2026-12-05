import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

/**
 * The monitors as `hyprctl monitors -j` reports them (HyprlandData). For headless tests
 * II_MONITORS_FAKE=<path to a JSON array in the same format> replaces them; with the hook set,
 * pages must not run `hyprctl keyword`.
 */
Item {
    id: root
    visible: false
    readonly property string fakePath: Quickshell.env("II_MONITORS_FAKE") ?? ""
    readonly property bool fake: fakePath.length > 0
    property var fakeList: []
    readonly property var monitors: fake ? fakeList : HyprlandData.monitors

    function find(name: string): var {
        return (monitors ?? []).find(m => m.name === name) ?? null;
    }

    FileView {
        path: root.fake ? root.fakePath : ""
        blockLoading: true
        onLoaded: root.fakeList = JSON.parse(text())
    }
}
