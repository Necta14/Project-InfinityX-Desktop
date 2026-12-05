# The Settings app

Project InfinityX Settings is a separate Quickshell window (`settings.qml`). It is modelled on the Settings app of Android 17 as shipped by Project Infinity X. Every page of this folder describes one area of that app.

![The Settings home list and the Infinity Suite hub](../images/settings-home.png)

## Contents

- [Opening the app](#opening-the-app)
- [Layout: two panes or one](#layout-two-panes-or-one)
- [Search](#search)
- [Going back, keyboard shortcuts and window buttons](#going-back-keyboard-shortcuts-and-window-buttons)
- [How changes are saved](#how-changes-are-saved)
- [Environment variables](#environment-variables)
- [The pages](#the-pages)

## Opening the app

- Click the settings button in the quick settings panel (right sidebar). It runs `qs -p <shell folder>/settings.qml`.
- From a terminal: `qs -p ~/.config/quickshell/infinityx/settings.qml`.

The shell does not need to be running with a special flag. The app reads and writes the same [`config.json`](../configuration.md) as the shell.

## Layout: two panes or one

- **Wide window (900 px or more):** the home list is on the left, the open page on the right.
- **Narrow window:** one pane at a time, like on a phone. A back button appears in the page header.

The home list has a greeting, the search bar, a round picture button, an optional banner with the device name, and one row per area. Rows are grouped like on the phone.

| Home row | Page |
|---|---|
| Infinity Suite | [Infinity Suite](infinity-suite.md) |
| Network & internet | [Network](network.md) |
| Connected devices | [Connected devices](connected-devices.md) |
| Display | [Display](display.md) |
| Wallpaper & style | [Wallpaper and style](wallpaper-and-style.md) |
| Apps | [Apps](apps.md) |
| Notifications | [Notifications](notifications.md) |
| Sound | [Sound](sound.md) |
| Battery | [Battery](battery.md) |
| Storage | [Storage](storage.md) |
| Security & privacy | [Security and privacy](security.md) |
| System | [System](system.md) |
| About | [About](about.md) |

Sub-pages (for example Wi-Fi inside Network & internet) are not on the home list. You reach them from their parent page, from the Infinity Suite hub or from the search.

## Search

Type in the search bar at the top of the home list. The results list the setting name and where it lives (`Page  >  Section`). Press Enter to open the first result, or click one. The app opens the page, scrolls to the row and flashes it. Esc clears the search.

The search list is a generated file (`modules/settings/searchIndex.json`). It only knows rows whose title is a plain translated string. Rows built from data (for example the list of Wi-Fi networks) are not searchable.

## Going back, keyboard shortcuts and window buttons

| Action | How |
|---|---|
| Go back one page | `Esc` or `Alt+Left` (not while a dialog is open or the search results are showing), or the back button |
| Next / previous category of the home list | `Ctrl+PageDown` / `Ctrl+PageUp` |
| Open the Settings style page | Click the round picture next to the search bar |
| Blur the home banner | Long press or right click on the banner |

The icons at the top right of the window are, from left to right:

- **Open the shell config file** (pencil). Right-click copies the path.
- **Priority window** (pin). Toggles between a normal tiled window and a floating window that stays on top on every workspace. It runs `scripts/settings/window-mode.sh` and needs `hyprctl`.
- **Close**.

They are shown when `windows.showTitlebar` is `true` (default).

## How changes are saved

Most switches, sliders and choices write to `config.json` the moment you change them, and the shell reacts at once. There is no Apply button. Some rows run a program instead (for example the system update). Those rows say so in their pages.

Settings that the app edits outside `config.json` are named in the page they belong to (for example Night Light state, Do Not Disturb, the Hotspot connection).

## Environment variables

These variables are read by `settings.qml`. They are meant for testing and screenshots.

| Variable | Effect |
|---|---|
| `II_SETTINGS_PAGE=<name>` | Open a page directly. `<name>` is the page file name without `.qml`, for example `BarConfig`, `LockScreenConfig`, `UpdatesConfig`. |
| `II_SETTINGS_ARGS='<json>'` | Arguments for the start page (used for sub-pages such as a monitor or an app). |
| `II_SETTINGS_LAYOUT=narrow` | Force the one-pane layout. |
| `II_SETTINGS_SCROLL=<px>` | Scroll the opened page by that many pixels. |
| `II_SETTINGS_NAV_TO=<page or back>` | Navigate shortly after start. |
| `II_SETTINGS_NAV_HOLD=<0..1>` | Freeze the page transition at that progress. |
| `II_SETTINGS_NAV_LOG=1` | Log how long each page took to load. |

Example:

```
II_SETTINGS_PAGE=EdgeLightConfig qs -p ~/.config/quickshell/infinityx/settings.qml
```

Page file names are listed in the `pages` array of `settings.qml`. [Development](../development.md) explains how to add one.

## The pages

- [Network and internet](network.md)
- [Connected devices](connected-devices.md)
- [Display](display.md)
- [Wallpaper and style](wallpaper-and-style.md)
- [Apps](apps.md)
- [Notifications](notifications.md)
- [Sound](sound.md)
- [Battery](battery.md)
- [Storage](storage.md)
- [Security and privacy](security.md)
- [System](system.md)
- [About](about.md)
- [Infinity Suite](infinity-suite.md) (hub and all its pages)
- [Theme store](../theme-store.md)
