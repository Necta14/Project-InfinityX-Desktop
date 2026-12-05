# Troubleshooting

## Contents

- [Reading the shell log](#reading-the-shell-log)
- [A reload failed](#a-reload-failed)
- [The shell does not start](#the-shell-does-not-start)
- [The Settings app does not start or looks wrong](#the-settings-app-does-not-start-or-looks-wrong)
- [A tool is missing](#a-tool-is-missing)
- [Colours do not update](#colours-do-not-update)
- [Fonts or icons are missing](#fonts-or-icons-are-missing)
- [A shortcut or command does nothing](#a-shortcut-or-command-does-nothing)
- [Options that seem to have no effect](#options-that-seem-to-have-no-effect)
- [Reporting a bug](#reporting-a-bug)

## Reading the shell log

The shell is a Quickshell configuration named `infinityx`.

```
qs -c infinityx log          # the log of the running shell
qs -c infinityx log -f       # follow it live
qs log -h                    # all log options (instance selection, filters)
```

Lines with `WARN` or `ERROR` matter most. A QML error names the file and line (`file:///.../modules/...qml:42: TypeError: ...`). Warnings that are normal and can be ignored:

- `Cannot open: file:///.../.face`, when you have no profile picture.
- A missing `translations/<locale>.json` for your locale. The shell then uses English.
- `hyprland_global_shortcuts` messages when Hyprland does not know the shortcut protocol yet at start.

To see what the shell is doing right now, call `qs -c infinityx ipc show` (targets and functions).

## A reload failed

Quickshell reloads the shell every time one of its files changes. If the new code has an error, a small popup at the top of the screen says **Quickshell: Reload failed** and shows the error. **The old version keeps running**: nothing is broken, but your last edit is not active. Fix the error (the popup and the log name the file and line) and save again. A successful reload shows "Quickshell reloaded".

If the shell is stuck or half-loaded, restart it: **Settings > System > Shell > Restart the shell**, or

```
qs -c infinityx kill
qs -c infinityx -d
```

The button **Reload Hyprland & Quickshell** in the quick settings panel reloads both.

## The shell does not start

1. Run it in a terminal to see the error: `qs -c infinityx`. Stop it with Ctrl+C when done.
2. Check that the config folder is `~/.config/quickshell/infinityx` (the name after `-c`).
3. An invalid [`config.json`](configuration.md) can keep options from loading. Move it aside and start again; the shell writes a new one with the defaults.
4. Make sure Hyprland is the running compositor and your Quickshell is recent enough. The installation guide, [installation.md](../../docs/installation.md), lists what is required.

## The Settings app does not start or looks wrong

- Start it from a terminal to see the error: `qs -p ~/.config/quickshell/infinityx/settings.qml`.
- It is a separate Quickshell process, so it keeps its own log: look at the terminal output.
- Open a single page to find the one that fails: `II_SETTINGS_PAGE=BarConfig qs -p ~/.config/quickshell/infinityx/settings.qml` (page names in [Settings](settings/index.md#environment-variables)).
- A page stuck on "Loading…" usually waits for a tool that is missing (see below).
- The window is too small or too large: it needs at least 420 by 500 px; set `QT_SCALE_FACTOR` in the pragma at the top of `settings.qml` to scale it.
- Rows are greyed out: they depend on a switch above them (for example the traffic monitor options need **Show in the bar**).
- Changes do not seem to save: check that `~/.config/infinityx/config.json` is writable.

## A tool is missing

Many rows use an external program and degrade when it is missing. Each Settings page lists what it needs. The common ones:

| Tool | Package (Arch name) | Used by |
|---|---|---|
| `nmcli` | `networkmanager` | Network pages, quick settings |
| `bluetoothctl` | `bluez-utils` | Bluetooth |
| `hyprctl` | `hyprland` | Monitors, workspaces, keyboard layouts, lock |
| `hyprsunset` | `hyprsunset` | Night Light |
| `brightnessctl`, `ddcutil` | same | Brightness |
| `kdialog` | `kdialog` | File choosers (wallpaper, VPN, themes) |
| `easyeffects` | `easyeffects` | Equalizer row and tile |
| `fprintd` | `fprintd` | Fingerprint |
| `checkupdates`, `paccache` | `pacman-contrib` | Updates, storage cleanup |
| `yay` or `paru` | AUR helper | AUR updates |
| `songrec` | `songrec` | Music recognition |
| `grim`, `magick`, `wl-copy`, `tesseract`, `swappy`, `wf-recorder` | `grim`, `imagemagick`, `wl-clipboard`, `tesseract`, `swappy`, `wf-recorder` | Region selector |
| `curl` | `curl` | Weather, theme store, random wallpapers |
| `rembg` | Python package in the shell's venv | Lock screen depth effect |

To check one quickly: `command -v <tool>`. Installing packages is described in [installation.md](../../docs/installation.md).

## Colours do not update

The shell colours are generated from the wallpaper by `scripts/colors/switchwall.sh` (Python, Material colour scripts) and loaded from `~/.local/state/quickshell/user/generated/colors.json`.

1. Choose a wallpaper again, or switch dark and light mode once. Both run the script.
2. Run the script by hand to see its error: `~/.config/quickshell/infinityx/scripts/colors/switchwall.sh --noswitch`.
3. Check the options **Color the shell and apps**, **Color Qt apps** and **Color the terminal** ([Colors](settings/wallpaper-and-style.md#colors)). Qt apps need `kde-material-you-colors`.
4. With a fixed accent (Basic colors tab) the colours do not follow the wallpaper. Choose a wallpaper colour to clear the accent.
5. If the shell colours are right but an app is not, that app may not follow GTK or Qt colour files; restart it.

## Fonts or icons are missing

- Text looks wrong or has boxes: the fonts of **Themes > Font style** are not installed. The defaults are Google Sans Flex (main, numbers, title), JetBrains Mono NF (monospace, Nerd icons), Readex Pro (reading) and Space Grotesk (expressive). Install them or enter the names of fonts you have. `fc-list | grep -i "<name>"` checks a name.
- Interface symbols look like empty squares or plain words: the **Material Symbols Rounded** font is not installed. It is a system font, not part of the shell folder; see [installation.md](../../docs/installation.md).
- App icons are generic: install an icon theme and check that your apps' desktop entries have icons. With **themed icons** on, app icons are drawn as single-colour glyphs on a tinted container (`appearance.themedIcons.enable`).
- Cheat sheet symbols need a Nerd Font.

## A shortcut or command does nothing

- Global shortcuts need a Hyprland binding such as `bind = SUPER, A, global, quickshell:sidebarRightToggle`. The shell does not bind keys. Names are in the [tour](tour.md#all-global-shortcuts).
- IPC: `qs -c infinityx ipc call <target> <function>`. If the target is unknown, the panel is not loaded (for example `edgeLight` while the feature is off, or `bar` while the bar is vertical and the horizontal one is not loaded). `qs -c infinityx ipc show` lists what is available.

## Options that seem to have no effect

- Check the key in [configuration](configuration.md) and that the file is valid JSON.
- Some options need a restart of the shell (`Restart the shell` in Settings > System).
- Options of a feature that is off are ignored: the Edge light, traffic monitor and battery bar are off by default.

## Reporting a bug

Open an issue in the project's repository and include:

1. What you did, what you expected and what happened. A screenshot or a short recording helps. Check it shows nothing private.
2. Your distribution and the versions: `qs --version`, `hyprctl version`, `uname -r`, your graphics driver.
3. The relevant part of the log: `qs -c infinityx log | tail -n 100` (remove anything private).
4. For Settings problems, the page name and the terminal output of the app started with `II_SETTINGS_PAGE=<page>`.
5. Whether it also happens with a fresh config: move `config.json` aside and try again.
6. Which tools from the table above are missing, if the problem is about a feature that needs one.
7. If a Romanian text appears somewhere, report it as well. See the language note in the [README](../README.md#language).

Do not paste API keys, passwords, tokens or the contents of `.env` files.
