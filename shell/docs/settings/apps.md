# Apps

**Settings > Apps** lists installed apps, default apps, apps that start at login and where your apps come from. The pages read desktop entries and package databases with small Python scripts in `scripts/settings/`. Only three actions change anything: setting a default app, editing autostart entries and uninstalling an app.

## Contents

- [Requirements](#requirements)
- [Apps (main page)](#apps-main-page)
- [All apps and App info](#all-apps-and-app-info)
- [Default apps](#default-apps)
- [Autostart](#autostart)
- [App sources](#app-sources)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| `python3` | All the Apps scripts | The pages stay on "Loading…". |
| `pacman` (and `paru` or `yay` for AUR) | Package source, version, size, uninstall | Apps then show as local or unknown. |
| `flatpak` | Flatpak apps, permissions, uninstall, force stop | Flatpak rows are hidden. |
| `xdg-settings`, `xdg-mime` | Default apps | Defaults cannot be changed. |
| `pkexec` (polkit) | Uninstalling a system package | The uninstall fails with "The authentication was cancelled." or "The app could not be removed." |
| `waydroid` | Android apps count | The Android section is hidden. |

**Administrator rights:** only **Uninstall** of a system package. It runs `pkexec pacman -R --noconfirm -- <package>` after a confirmation dialog, and polkit asks for your password. Core packages (the kernel, `pacman`, `polkit`, `sudo`, `networkmanager`, Quickshell and similar) cannot be uninstalled from here. Flatpak apps are removed without a password prompt.

## Apps (main page)

| Row | What it does |
|---|---|
| All apps | Opens [All apps](#all-apps-and-app-info). The summary shows the count. |
| Default apps | Opens [Default apps](#default-apps). |
| Autostart apps | Opens [Autostart](#autostart). The summary shows how many apps start at login. |
| App sources | Opens [App sources](#app-sources). The summary lists the sources found. |

## All apps and App info

**All apps** lists every desktop entry with a search field, filter chips per source (All, and the sources present) and a **Sort** dialog (Sort by name, Sort by size, Recently installed). Click an app for **App info**.

**App info** shows the icon, name and version, and these actions:

| Action | What it does |
|---|---|
| Open | Starts the app. |
| Uninstall | Removes the package (see above). A banner "Could not uninstall" appears on failure. |
| Force stop | Kills the app's processes (`flatpak kill` for Flatpak apps, `kill -KILL` otherwise) after a warning that unsaved work is lost. |

| Row | What it does |
|---|---|
| Permissions | For Flatpak apps, lists their permissions. Other apps show "No special permissions". |
| Storage | Size of the package. |
| Open by default | Shows for how many file types the app is the default, and lets you make it the default (dialog with Default / Not default per type). |
| Start at login | Switch. Adds the app to your autostart folder or removes it. |
| Package: Source, Package name, Installed on / Added on, Website | Read-only details. |

## Default apps

**Settings > Apps > Default apps.** One row per kind: Browser, Email, File manager, Terminal, Text editor, Image viewer, Video player, Music player, PDF viewer, Archive manager, Documents, Spreadsheets, Presentations. Click a row to choose among the installed apps that can do it. If there is none the dialog says "No installed app can do this."

| Kind | What is changed |
|---|---|
| Browser | `xdg-settings set default-web-browser` |
| Terminal | The chosen id is put first in `xdg-terminals.list` (read by `xdg-terminal-exec`). The shell's own terminal command stays `apps.terminal` (default `kitty -1`). |
| Others | `xdg-mime default` for the matching MIME types |

## Autostart

**Settings > Apps > Autostart apps.** Edits `~/.config/autostart`.

| Element | What it does |
|---|---|
| Start at login (list) | Each entry has a switch. Off keeps the entry but sets `Hidden=true`. Click an entry to remove it (after a confirmation); the app stays installed. |
| Add app | Dialog with the installed apps. Copies the app's desktop entry into the autostart folder. |
| Started by the desktop | Commands started by your Hyprland configuration (`exec-once`). Shown for reference only. They are not changed here. |

## App sources

**Settings > Apps > App sources.** Read-only overview.

| Section | Content |
|---|---|
| System packages | Number of installed pacman packages. |
| AUR | Number of foreign packages and the helper (`paru` or `yay`). |
| Flatpak | Remotes (User, System) with their app counts. |
| AppImage | AppImage files found in the usual folders. |
| Android | Waydroid and its installed Android apps. |
| Software updates | Opens [System > Software updates](system.md#software-updates). |
