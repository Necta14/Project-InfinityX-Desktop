# Quick settings

The right sidebar holds the quick settings panel, the notification list and a calendar, to-do and timer area. The quick settings panel is styled after Android 17: a header with the clock and date, sliders, and pages of tiles.

![Options of the QS Panel page](../images/settings-qs-panel.png)

## Contents

- [Opening it](#opening-it)
- [Layout](#layout)
- [Tiles](#tiles)
- [Editing the tiles](#editing-the-tiles)
- [Dialogs](#dialogs)
- [The header image](#the-header-image)
- [Options](#options)

## Opening it

| How | Command or name |
|---|---|
| IPC | `qs -c infinityx ipc call sidebarRight toggle` (also `open`, `close`) |
| Global shortcuts | `sidebarRightToggle`, `sidebarRightOpen`, `sidebarRightClose` |
| Corners | Click or hover the screen corners (**QS Panel > Corner open**, on by default) |

## Layout

Top to bottom: the header (clock, long date, uptime), optional sliders for brightness, volume and microphone, a paged grid of tiles with page dots, and a footer with **Edit tiles**, **Reload Hyprland & Quickshell**, **Settings** and **Session** buttons. Below the panel are the notification list and a group with **Calendar**, **To Do** and **Timer** tabs.

There are two styles: `android` (default) and `classic` (the original row of small toggles). Switch with **QS Panel > Quick toggles** (`sidebar.quickToggles.style`).

## Tiles

Tiles can be large (two columns) or small (one column). Their types:

| Type id | Name | Needs |
|---|---|---|
| `network` | Internet | NetworkManager |
| `bluetooth` | Bluetooth | BlueZ |
| `audio` | Audio output | audio server |
| `mic` | Audio input | audio server |
| `nightLight` | Night Light | `hyprsunset` |
| `darkMode` | Dark Mode | the colour scripts of the shell |
| `idleInhibitor` | Keep awake | none |
| `notifications` | Notifications (Do Not Disturb) | none |
| `easyEffects` | EasyEffects | `easyeffects` |
| `cloudflareWarp` | Cloudflare WARP | `warp-cli` |
| `gameMode` | Game mode | Hyprland |
| `screenSnip` | Screen snip | the [region selector](../tour.md#region-selector-and-screenshots) tools |
| `colorPicker` | Color picker | `hyprpicker` |
| `onScreenKeyboard` | Virtual Keyboard | none |
| `powerProfile` | Power Profile | `power-profiles-daemon` |
| `musicRecognition` | Identify Music | `songrec` |
| `antiFlashbang` | Anti-flashbang | Hyprland shader support |

The default set is `network`, `bluetooth`, `audio`, `nightLight`, `idleInhibitor`, `mic`, `darkMode`, `notifications`. A tile whose tool is missing does nothing when pressed.

## Editing the tiles

Press **Edit tiles** in the footer. In edit mode you can drag tiles to reorder them, tap a tile to switch between large and small, press **−** to remove it, and add tiles from **Available tiles**. **Reset** restores the default set and **Done** leaves edit mode. The result is stored in `sidebar.quickToggles.android.toggles` as a list of `{ "type": ..., "size": 1 or 2 }`.

## Dialogs

Five tiles (Internet, Bluetooth, Audio output, Audio input, Night Light) can open a dialog inside the sidebar: Wi-Fi networks, Bluetooth devices, audio devices with a volume mixer, and Night Light. They are the same actions as in [Network](../settings/network.md), [Connected devices](../settings/connected-devices.md), [Sound](../settings/sound.md) and [Display](../settings/display.md).

## The header image

`sidebar.quickPanel.background.enable` shows a picture behind the clock and date. `imagePath` is a picture file (empty uses the current wallpaper). `fullPanel` chooses header only (`false`) or the whole panel, blurred and darker (`true`). `headerHeight` (default 200) and `dim` (45 %) tune it. A theme pack can set these options (the picture is then written as `@pack/<file>`; see [theme packs](../theme-packs.md)).

## Options

| Option | Key | Default |
|---|---|---|
| Keep right sidebar loaded (about 15 MB more memory, faster open) | `sidebar.keepRightSidebarLoaded` | `true` |
| Sliders enabled | `sidebar.quickSliders.enable` | `false` |
| Brightness, volume, microphone slider | `sidebar.quickSliders.showBrightness`, `showVolume`, `showMic` | `true`, `true`, `false` |
| Button next to the brightness slider | `sidebar.quickToggles.android.brightnessSideAction` | `nightLight` (or `antiFlashbang`, `none`) |
| Tile shape | `sidebar.quickToggles.android.tileShape` | `pill` (or `rounded`, `square`) |
| Grid columns | `sidebar.quickToggles.android.tileColumns` | 4 |
| Rows per page | `sidebar.quickToggles.android.maxRowsPerPage` | 4 |

See the [QS Panel page](../settings/infinity-suite.md#qs-panel) and the [reference](../configuration.md#sidebars-sidebar) for the rest.
