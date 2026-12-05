.pragma library

// Start menu tree (Super). Structure after Omarchy's "Go…" menu (basecamp/omarchy, MIT,
// default/omarchy/omarchy-menu.jsonc), adapted to Arch-based systems + Project InfinityX.
//
// Labels are English source strings. `Translation.tr` below is only a marker so the translation
// tools find them; StartMenu.qml translates them at display time (this library has no access
// to the real service). Brand names are left as plain strings on purpose.
//
// Item fields:
//   id      dotted path; the parent is everything before the last dot ("root" for top level)
//   label   text; icon = Material Symbol name
//   view    "apps" | "keybindings"            -> opens a special list
//   cmd     shell command (bash -c)           -> runs detached, menu closes
//   term    shell command run in a floating terminal that waits for Enter
//   global  Quickshell global shortcut name   -> hyprctl dispatch hl.dsp.global("quickshell:<name>")
//   state   GlobalStates property set to true
//   fn      internal function name handled by StartMenu.qml
//   soon    true -> listed, dimmed, does nothing yet
//   needs   a command the item cannot work without: the item is hidden when it is not installed
// An item with none of these is a submenu.

const Translation = { tr: text => text };

const qsDir = "$HOME/.config/quickshell/infinityx";
const hyprDir = "$HOME/.config/hypr";
const projectUrl = "https://github.com/Necta14/Project-InfinityX-Desktop";

var items = [
    { id: "apps", label: Translation.tr("Apps"), icon: "apps", view: "apps" },

    { id: "learn", label: Translation.tr("Learn"), icon: "school" },
    { id: "learn.keybindings", label: Translation.tr("Keybindings"), icon: "keyboard", view: "keybindings" },
    { id: "learn.infinityx", label: "Project InfinityX", icon: "all_inclusive", cmd: `xdg-open ${projectUrl}` },
    { id: "learn.hyprland", label: "Hyprland", icon: "water_drop", cmd: "xdg-open https://wiki.hypr.land/" },
    { id: "learn.quickshell", label: "Quickshell", icon: "widgets", cmd: "xdg-open https://quickshell.org/docs/" },
    { id: "learn.cachyos", label: "CachyOS", icon: "rocket", cmd: "xdg-open https://wiki.cachyos.org/", needs: "cachyos-hello" },
    { id: "learn.arch", label: "Arch", icon: "landscape", cmd: "xdg-open https://wiki.archlinux.org/" },
    { id: "learn.material", label: "Material 3", icon: "palette", cmd: "xdg-open https://m3.material.io/" },
    { id: "learn.fish", label: "Fish", icon: "terminal", cmd: "xdg-open https://fishshell.com/docs/current/", needs: "fish" },

    { id: "appearance", label: Translation.tr("Appearance"), icon: "brush" },
    { id: "appearance.theme", label: Translation.tr("Theme"), icon: "format_paint", state: "themePickerOpen" },
    { id: "appearance.background", label: Translation.tr("Background"), icon: "wallpaper", state: "wallpaperSelectorOpen" },
    { id: "appearance.random", label: Translation.tr("Random background"), icon: "shuffle", global: "wallpaperSelectorRandom" },
    { id: "appearance.darklight", label: Translation.tr("Light / Dark"), icon: "contrast", global: "toggleLightDark" },
    { id: "appearance.bar", label: Translation.tr("Menu Bar"), icon: "toolbar", fn: "toggleBar" },
    { id: "appearance.dock", label: Translation.tr("Dock"), icon: "dock_to_bottom", fn: "toggleDock" },
    { id: "appearance.nightlight", label: Translation.tr("Night Light"), icon: "nightlight", fn: "toggleNightLight" },
    { id: "appearance.settings", label: Translation.tr("Shell settings"), icon: "tune", cmd: `qs -p "${qsDir}/settings.qml"` },

    { id: "trigger", label: Translation.tr("Trigger"), icon: "bolt" },
    { id: "trigger.capture", label: Translation.tr("Capture"), icon: "screenshot_region" },
    { id: "trigger.capture.region", label: Translation.tr("Screenshot region"), icon: "screenshot_region", global: "regionScreenshot" },
    { id: "trigger.capture.screen", label: Translation.tr("Screenshot screen"), icon: "fullscreen", cmd: "sleep 0.4; grim -o \"$(hyprctl activeworkspace -j | jq -r '.monitor')\" - | wl-copy" },
    { id: "trigger.capture.recordregion", label: Translation.tr("Record region"), icon: "videocam", global: "regionRecord" },
    { id: "trigger.capture.recordscreen", label: Translation.tr("Record screen + sound"), icon: "screen_record", cmd: `"${qsDir}/scripts/videos/record.sh" --fullscreen --sound` },
    { id: "trigger.capture.ocr", label: Translation.tr("Text from screen (OCR)"), icon: "document_scanner", global: "regionOcr" },
    { id: "trigger.capture.lens", label: "Google Lens", icon: "image_search", global: "regionSearch" },
    { id: "trigger.capture.color", label: Translation.tr("Color picker"), icon: "colorize", cmd: "sleep 0.3; hyprpicker -a", needs: "hyprpicker" },
    { id: "trigger.clipboard", label: Translation.tr("Clipboard history"), icon: "content_paste", global: "overviewClipboardToggle" },
    { id: "trigger.emoji", label: Translation.tr("Emoji"), icon: "mood", global: "overviewEmojiToggle" },
    { id: "trigger.translate", label: Translation.tr("Translate screen"), icon: "translate", global: "screenTranslate" },
    { id: "trigger.toggle", label: Translation.tr("Toggle"), icon: "toggle_on" },
    { id: "trigger.toggle.dnd", label: Translation.tr("Do Not Disturb"), icon: "do_not_disturb_on", fn: "toggleDnd" },
    { id: "trigger.toggle.osk", label: Translation.tr("On-screen keyboard"), icon: "keyboard_alt", state: "oskOpen" },
    { id: "trigger.toggle.fan", label: Translation.tr("Fan profile"), icon: "mode_fan", fn: "cycleFan" },
    { id: "trigger.phone", label: Translation.tr("Phone"), icon: "smartphone" },
    { id: "trigger.phone.hub", label: "Phone Hub", icon: "phone_android", cmd: `"${qsDir}/scripts/phonehub/toggle.sh"`, needs: "kdeconnect-cli" },
    { id: "trigger.phone.send", label: Translation.tr("Send files to phone"), icon: "send_to_mobile", cmd: `"${qsDir}/scripts/phonehub/send.sh"`, needs: "kdeconnect-cli" },

    { id: "setup", label: Translation.tr("Setup"), icon: "settings" },
    { id: "setup.audio", label: Translation.tr("Audio"), icon: "volume_up", cmd: "~/.config/hypr/hyprland/scripts/launch_first_available.sh pavucontrol-qt pavucontrol" },
    { id: "setup.network", label: Translation.tr("Network"), icon: "wifi", cmd: "kcmshell6 kcm_networkmanagement", needs: "kcmshell6" },
    { id: "setup.bluetooth", label: Translation.tr("Bluetooth"), icon: "bluetooth", cmd: "kcmshell6 kcm_bluetooth", needs: "kcmshell6" },
    { id: "setup.monitors", label: Translation.tr("Monitors"), icon: "monitor", cmd: "nwg-displays", needs: "nwg-displays" },
    { id: "setup.power", label: Translation.tr("Power Profile"), icon: "battery_charging_full", cmd: "kcmshell6 kcm_powerdevilprofilesconfig", needs: "kcmshell6" },
    { id: "setup.config", label: Translation.tr("Config"), icon: "folder_code" },
    { id: "setup.config.keybinds", label: Translation.tr("Keybindings"), icon: "keyboard", cmd: `xdg-open "${hyprDir}/custom/keybinds.lua"` },
    { id: "setup.config.hyprland", label: "Hyprland", icon: "water_drop", cmd: `xdg-open "${hyprDir}/custom"` },
    { id: "setup.config.monitors", label: Translation.tr("Monitors file"), icon: "monitor", cmd: `xdg-open "${hyprDir}/monitors.lua"` },
    { id: "setup.config.shell", label: Translation.tr("Shell (config.json)"), icon: "data_object", cmd: "xdg-open \"$HOME/.config/infinityx/config.json\"" },
    { id: "setup.config.fish", label: "Fish", icon: "terminal", cmd: "xdg-open \"$HOME/.config/fish/config.fish\"", needs: "fish" },
    { id: "setup.users", label: Translation.tr("Users"), icon: "person", cmd: "kcmshell6 kcm_users", needs: "kcmshell6" },

    { id: "install", label: Translation.tr("Install"), icon: "download" },
    { id: "install.package", label: Translation.tr("Package (repo + AUR)"), icon: "package_2", term: "yay -Slq | fzf --multi --preview 'yay -Si {1}' --preview-window=right:60% | xargs -ro yay -S", needs: "yay" },
    { id: "install.flatpak", label: "Flatpak", icon: "deployed_code", term: "flatpak remote-ls flathub --app --columns=application | fzf --multi --preview 'flatpak remote-info flathub {1}' | xargs -ro flatpak install flathub", needs: "flatpak" },
    { id: "install.cachyos", label: "CachyOS Hello", icon: "rocket_launch", cmd: "cachyos-hello", needs: "cachyos-hello" },

    { id: "remove", label: Translation.tr("Remove"), icon: "delete" },
    { id: "remove.package", label: Translation.tr("Package"), icon: "package_2", term: "yay -Qqe | fzf --multi --preview 'yay -Qi {1}' --preview-window=right:60% | xargs -ro sudo pacman -R", needs: "yay" },
    { id: "remove.flatpak", label: "Flatpak", icon: "deployed_code", term: "flatpak list --app --columns=application | fzf --multi --preview 'flatpak info {1}' | xargs -ro flatpak uninstall", needs: "flatpak" },
    { id: "remove.orphans", label: Translation.tr("Orphan packages"), icon: "cleaning_services", term: "pacman -Qdtq | sudo pacman -Rns -" },

    { id: "update", label: Translation.tr("Update"), icon: "sync" },
    { id: "update.system", label: Translation.tr("System (yay)"), icon: "system_update", term: "yay -Syu", needs: "yay" },
    { id: "update.flatpak", label: "Flatpak", icon: "deployed_code", term: "flatpak update", needs: "flatpak" },
    { id: "update.shell", label: Translation.tr("Rebuild Quickshell"), icon: "build", term: "refa-shell", needs: "refa-shell" },
    { id: "update.restartshell", label: Translation.tr("Restart shell"), icon: "restart_alt", cmd: "killall ydotool qs quickshell; qs -c infinityx -d" },
    { id: "update.hyprland", label: Translation.tr("Reload Hyprland"), icon: "refresh", cmd: "hyprctl reload" },

    { id: "about", label: Translation.tr("About"), icon: "info", term: "fastfetch" },

    { id: "system", label: Translation.tr("System"), icon: "power_settings_new" },
    { id: "system.lock", label: Translation.tr("Lock"), icon: "lock", cmd: "loginctl lock-session" },
    { id: "system.suspend", label: Translation.tr("Suspend"), icon: "bedtime", cmd: "systemctl suspend || loginctl suspend" },
    { id: "system.logout", label: Translation.tr("Logout"), icon: "logout", cmd: "uwsm stop || hyprctl dispatch 'hl.dsp.exit()'" },
    { id: "system.reboot", label: Translation.tr("Reboot"), icon: "restart_alt", cmd: "systemctl reboot || loginctl reboot" },
    { id: "system.firmware", label: Translation.tr("Reboot to BIOS"), icon: "memory", cmd: "systemctl reboot --firmware-setup" },
    { id: "system.shutdown", label: Translation.tr("Shutdown"), icon: "power_settings_new", cmd: "systemctl poweroff || loginctl poweroff" },
];

function parentOf(id) {
    const i = id.lastIndexOf(".");
    return i < 0 ? "root" : id.slice(0, i);
}

function find(id) {
    return items.find(it => it.id === id) || null;
}

function isMenu(it) {
    return !!it && !it.view && !it.cmd && !it.term && !it.global && !it.state && !it.fn && !it.soon;
}

// Commands that are not installed (filled in by StartMenu.qml): items that need one are hidden.
var missing = {};
function setMissing(commands) {
    missing = {};
    for (const c of commands)
        missing[c] = true;
}
function neededCommands() {
    return [...new Set(items.filter(it => it.needs).map(it => it.needs))];
}
function available(it) {
    return !(it.needs && missing[it.needs]);
}

function children(menuId) {
    return items.filter(it => parentOf(it.id) === menuId && available(it));
}

// `tr` translates a label; every function that returns text for the user takes it.
const identity = text => text;

function title(menuId, tr = identity) {
    if (menuId === "root")
        return tr(Translation.tr("Go"));
    const it = find(menuId);
    return it ? tr(it.label) : menuId;
}

function path(id, tr = identity) {
    const parts = [];
    let cur = find(parentOf(id));
    while (cur) {
        parts.unshift(tr(cur.label));
        cur = find(parentOf(cur.id));
    }
    return parts.join(" › ");
}

// Whole-tree search from the root: label prefix beats word prefix beats substring; shallower wins.
function search(query, tr = identity) {
    const q = String(query || "").toLowerCase().trim();
    if (!q)
        return [];
    const scored = [];
    for (const it of items) {
        if (!available(it))
            continue;
        const label = tr(it.label).toLowerCase();
        let score;
        if (label === q) score = 0;
        else if (label.startsWith(q)) score = 1;
        else if (label.split(/\s+/).some(w => w.startsWith(q))) score = 2;
        else if (label.includes(q)) score = 3;
        else continue;
        scored.push({ it: it, score: score * 10 + it.id.split(".").length });
    }
    scored.sort((a, b) => a.score - b.score);
    return scored.map(s => s.it);
}

// Hyprland modmask bits -> "SUPER SHIFT + K"
function modsText(mask) {
    const names = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]];
    return names.filter(n => (mask & n[0]) !== 0).map(n => n[1]).join(" ");
}

function keyText(key) {
    const map = { "SUPER_L": "", "SUPER_R": "", "Return": "RETURN", "space": "SPACE", "Escape": "ESCAPE",
        "Slash": "/", "Period": ".", "Tab": "TAB", "Print": "PRINT", "Delete": "DELETE" };
    if (key in map)
        return map[key];
    return key.length === 1 ? key.toUpperCase() : key;
}

function bindText(b) {
    const mods = modsText(b.modmask);
    const key = keyText(b.key);
    if (!mods)
        return key;
    return key ? `${mods} + ${key}` : mods;
}
