pragma Singleton
import QtQuick
import Quickshell
import qs.services
import qs.modules.common

/**
 * Small helpers shared by the Apps pages of the Settings app: labels for app sources,
 * sizes and dates, the list of launchable apps and the scripts folder.
 */
Singleton {
    id: root

    readonly property string scripts: Quickshell.shellPath("scripts/settings")

    function sourceLabel(source) {
        switch (source) {
        case "pacman": return Translation.tr("System packages");
        case "aur": return Translation.tr("AUR");
        case "flatpak": return Translation.tr("Flatpak");
        case "appimage": return Translation.tr("AppImage");
        case "android": return Translation.tr("Android (Waydroid)");
        case "local": return Translation.tr("Other");
        default: return "";
        }
    }

    function sourceIcon(source) {
        switch (source) {
        case "pacman": return "inventory_2";
        case "aur": return "deployed_code_history";
        case "flatpak": return "deployed_code";
        case "appimage": return "package_2";
        case "android": return "android";
        default: return "apps";
        }
    }

    function formatBytes(bytes) {
        if (!bytes || bytes <= 0) return "";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let value = bytes, i = 0;
        while (value >= 1024 && i < units.length - 1) {
            value /= 1024;
            i++;
        }
        return `${value >= 100 || i === 0 ? Math.round(value) : value.toFixed(1)} ${units[i]}`;
    }

    function formatDate(epoch) {
        return epoch > 0 ? Qt.locale().toString(new Date(epoch * 1000), "d MMM yyyy") : "";
    }

    // Launchable apps (what the launcher shows), unique by id
    function launchableApps() {
        const seen = {};
        const out = [];
        const all = DesktopEntries.applications.values;
        for (let i = 0; i < all.length; i++) {
            const a = all[i];
            if (a.noDisplay || seen[a.id]) continue;
            seen[a.id] = true;
            out.push(a);
        }
        return out;
    }
}
