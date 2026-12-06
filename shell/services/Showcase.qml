pragma Singleton

import QtQuick
import Quickshell
import qs.modules.common

/**
 * Showcase mode: generic names instead of personal ones, for screenshots and screen recordings.
 * Only what is displayed changes; every action keeps using the real name.
 * The File Manager follows the same switch with a demo home folder and generic drive names.
 */
Singleton {
    id: root

    readonly property bool enabled: Config.options.showcase.enable

    // The connected network gets the first name, the others the next ones as they are first seen
    readonly property list<string> wifiNames: ["Home Wi-Fi", "Living room", "Cafe Guest", "Office", "Studio", "Library", "Workshop", "Garden", "Guest house"]
    readonly property string hotspotName: "InfinityX Hotspot"
    property var assigned: ({})
    property int assignedCount: 0

    // The name to display for a Wi-Fi network or a saved connection
    function wifi(name: string): string {
        if (!root.enabled || name.length === 0) return name;
        if (name === Network.networkName) return Network.ethernet ? name : root.wifiNames[0];
        if (root.assigned[name] === undefined) {
            root.assignedCount += 1;
            root.assigned[name] = root.wifiNames[root.assignedCount] ?? ("Network " + root.assignedCount);
        }
        return root.assigned[name];
    }

    // What the bar, the quick toggles and the tooltips show as the current network
    readonly property string networkName: root.wifi(Network.networkName)
}
