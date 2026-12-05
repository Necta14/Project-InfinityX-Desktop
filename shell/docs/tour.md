# A tour of the desktop

This page walks through every surface of the shell, says how to open it and which Settings page configures it.

## Contents

- [How to open things: IPC and global shortcuts](#how-to-open-things-ipc-and-global-shortcuts)
- [Bar](#bar)
- [Dock](#dock)
- [Left sidebar](#left-sidebar)
- [Right sidebar and quick settings](#right-sidebar-and-quick-settings)
- [Notifications](#notifications)
- [On-screen display](#on-screen-display)
- [Media controls](#media-controls)
- [Overview and search](#overview-and-search)
- [Lock screen](#lock-screen)
- [Session (power) screen](#session-power-screen)
- [Wallpaper selector](#wallpaper-selector)
- [Wallpaper layer: clock and widgets](#wallpaper-layer-clock-and-widgets)
- [On-screen keyboard](#on-screen-keyboard)
- [Cheat sheet](#cheat-sheet)
- [Overlay](#overlay)
- [Region selector and screenshots](#region-selector-and-screenshots)
- [Screen translator](#screen-translator)
- [Edge light](#edge-light)
- [Authentication dialog](#authentication-dialog)
- [Screen corners](#screen-corners)
- [Settings app, Phone Hub, Theme store](#settings-app-phone-hub-theme-store)
- [The Windows-style panel family (start menu)](#the-windows-style-panel-family-start-menu)
- [All IPC targets](#all-ipc-targets)
- [All global shortcuts](#all-global-shortcuts)

![The Settings home list and Infinity Suite hub](images/settings-home.png)

## How to open things: IPC and global shortcuts

Every panel with a command is reachable in two ways.

**IPC** (from a terminal, a script or a keybind with `exec`):

```
qs -c infinityx ipc call <target> <function>
```

`qs -c infinityx ipc show` lists every target of the running shell with its functions.

**Global shortcuts.** The shell registers named shortcuts with Hyprland. Bind a key to one in your Hyprland configuration with a `global` dispatcher and the name below, for example `bind = SUPER, A, global, quickshell:sidebarRightToggle`. The shell does not choose keys for you: the key bindings live in your Hyprland configuration, which is why this page lists names, not keys. (The application id of the shortcuts is `quickshell`.)

Most panels have `toggle`, `open` and `close` functions. The functions of the others are listed with the panel. All targets and shortcut names are collected at the [end of this page](#all-ipc-targets).

## Bar

| | |
|---|---|
| What it shows | Left: the left sidebar button (the `infinity` icon by default) and the active window. Middle: resource meters, media, workspaces, the clock, utility buttons (screen snip, colour picker, keyboard, dark mode, ...) and the battery. Right: the right sidebar button with indicators (keyboard layout, unread notification count and others), the tray and the weather. Optional: the network traffic monitor and a battery bar along the bar's edge. Scrolling over the left part changes brightness; scrolling over the right part changes volume. |
| Position | Top, bottom, left (vertical) or right (vertical) |
| Open or close | IPC `bar` with `toggle`, `open`, `close`. Shortcuts `barToggle`, `barOpen`, `barClose`. A bar set to auto-hide appears when you move the pointer to its edge or hold Super. |
| Show workspace numbers | Shortcut `workspaceNumber` ("Hold to show workspace numbers, release to show icons") |
| Configured in | [Statusbar](settings/infinity-suite.md#statusbar); see [bar indicators](features/bar-indicators.md) |

## Dock

| | |
|---|---|
| What it shows | Pinned and running apps. Off by default. Reveals on hover or stays pinned. |
| Open or close | No IPC or shortcut. Move the pointer to the screen edge. |
| Configured in | [Navigation > Dock](settings/infinity-suite.md#navigation) (`dock.*`) |

## Left sidebar

| | |
|---|---|
| What it shows | Tabs: **Intelligence** (AI chat), **Notifications**, **Quick Glance**, **Translator** (if enabled), **Anime** (if allowed). |
| Open or close | IPC `sidebarLeft` with `toggle`, `open`, `close`. Shortcuts `sidebarLeftToggle`, `sidebarLeftOpen`, `sidebarLeftClose`, and `sidebarLeftToggleDetach` ("Detach left sidebar into a window/Attach it back"). Screen corners also open it. |
| Configured in | [QS Panel](settings/infinity-suite.md#qs-panel) (translator, corners); [General > Policies](settings/infinity-suite.md#general) (AI and anime tabs); [Services](settings/infinity-suite.md#services) (AI system prompt) |

The AI chat needs an API key for the model you pick (type `/key` in the sidebar for instructions). Chats and keys are kept by the shell, not in `config.json`.

## Right sidebar and quick settings

| | |
|---|---|
| What it shows | The Android-style quick settings panel (header, sliders, tiles), the notification list, and a bottom group with Calendar, To Do and Timer. |
| Open or close | IPC `sidebarRight` with `toggle`, `open`, `close`. Shortcuts `sidebarRightToggle`, `sidebarRightOpen`, `sidebarRightClose`. |
| Configured in | [QS Panel](settings/infinity-suite.md#qs-panel); see [quick settings](features/quick-settings.md) |

## Notifications

| | |
|---|---|
| What it shows | Pop-ups from the shell's own notification daemon. The full list is in the right sidebar. Pop-ups are hidden while Do Not Disturb is on or the right sidebar is open. |
| Open or close | Nothing to open. Do Not Disturb: shortcut `dndToggle` ("Toggles Do Not Disturb and shows it on the OSD"), the quick settings tile, or [Settings > Notifications](settings/notifications.md). |
| Configured in | [Notifications](settings/notifications.md) |

If another notification daemon is already running, the shell offers to stop it (`conflictKiller.*`).

## On-screen display

| | |
|---|---|
| What it shows | Indicators for **Volume**, **Brightness**, **Gamma**, **Do Not Disturb** and **Fan** (profile of `fan-curve.service`, when it runs). |
| Open or close | IPC `osdVolume`: `trigger`, `hide`, `toggle`, `showIndicator(id: string)`. Shortcuts `osdVolumeTrigger`, `osdVolumeHide`, `dndToggle`, `fanCycle` ("Cycles the fan profile (Silent, Normal, Fast, Ultra) and shows it on the OSD"). |
| Related IPC | `brightness`: `increment`, `decrement` (shortcuts `brightnessIncrease`, `brightnessDecrease`). `fan`: `cycle`, `set(id: string)`, `get`. |
| Configured in | [Buttons > On-screen display](settings/infinity-suite.md#buttons) (`osd.timeout`) |

## Media controls

| | |
|---|---|
| What it shows | A card per media player (MPRIS), with cover art and controls. "No active player" when there is none. |
| Open or close | IPC `mediaControls`: `toggle`, `open`, `close`. Shortcuts `mediaControlsToggle`, `mediaControlsOpen`, `mediaControlsClose`. |
| Player control | IPC `mpris`: `pauseAll`, `playPause`, `previous`, `next`. |
| Configured in | `media.filterDuplicatePlayers` (config file only) |

## Overview and search

| | |
|---|---|
| What it shows | A search bar (apps, actions, clipboard history, emojis, maths, shell commands, web search) and a grid of workspaces with window previews. |
| Open or close | IPC target `search`: `toggle`, `open`, `close`, `workspacesToggle`, `clipboardToggle`, `toggleReleaseInterrupt`. Shortcuts `searchToggle`, `searchToggleRelease` ("Toggles search on release"), `searchToggleReleaseInterrupt`, `overviewWorkspacesToggle`, `overviewWorkspacesClose`, `overviewClipboardToggle`, `overviewEmojiToggle`. |
| Search prefixes | `/` actions, `>` apps, `;` clipboard, `:` emojis, `=` maths, `$` shell command, `?` web search (changeable in [Services > Search](settings/infinity-suite.md#services)). |
| Built-in actions | `accentcolor`, `dark`, `light`, `konachanwallpaper`, `superpaste`, `todo`, `wallpaper`, `wipeclipboard`, plus any script you put in `~/.config/infinityx/actions/`. |
| Configured in | [Navigation > Overview](settings/infinity-suite.md#navigation); [Services > Search](settings/infinity-suite.md#services) |

Typing `sudo` as the first word of a shell command opens a terminal for it, so the password prompt never happens inside the shell.

## Lock screen

| | |
|---|---|
| What it shows | Clock, optional widgets, weather effects, depth effect, password field, power buttons. |
| Open or close | IPC `lock`: `activate`, `focus`. Shortcuts `lock` ("Locks the screen"), `lockFocus`. |
| Configured in | [Lockscreen](settings/infinity-suite.md#lock-screen); see [lock screen](features/lock-screen.md) |

## Session (power) screen

| | |
|---|---|
| What it shows | Buttons: Lock, Sleep, Logout, Task Manager, Hibernate, Shutdown, Reboot, Reboot to firmware settings. Arrow keys and Enter select, Esc cancels. It warns when a download or your package manager is running. |
| Open or close | IPC `session`: `toggle`, `open`, `close`. Shortcuts `sessionToggle`, `sessionOpen`, `sessionClose`. Also the **Session** button of the quick settings panel. |
| Configured in | `lock.security.requirePasswordToPower` ([Lockscreen](settings/infinity-suite.md#lock-screen)); the commands are `apps.*` in the [reference](configuration.md#apps-apps) |

## Wallpaper selector

| | |
|---|---|
| What it shows | A browser for your wallpaper folders with thumbnails. Picking one applies it and regenerates the colours. |
| Open or close | IPC `wallpaperSelector`: `toggle`, `random` ("Select random wallpaper in current folder"). Shortcuts `wallpaperSelectorToggle`, `wallpaperSelectorRandom`. |
| Apply from a script | IPC `wallpapers`: `apply(path: string)`. |
| Theme | IPC `theme`: `toggleLightDark`. Shortcut `toggleLightDark`. |
| Configured in | [Tools > Wallpaper selector](settings/infinity-suite.md#tools-overlays-and-tools) (system file picker); [Wallpaper & style](settings/wallpaper-and-style.md) |

## Wallpaper layer: clock and widgets

The background panel draws the wallpaper (still, video thumbnail or [animated](features/animated-wallpapers.md)), parallax, the desktop clock, the quote and the weather widget. No command. Configured in [Desktop clock & widgets](settings/infinity-suite.md#desktop-clock--widgets-background); see [desktop clock](features/desktop-clock.md).

## On-screen keyboard

| | |
|---|---|
| What it shows | A touch keyboard whose layout follows the active Hyprland layout. |
| Open or close | IPC `osk`: `toggle`, `open`, `close`. Shortcuts `oskToggle`, `oskOpen`, `oskClose`. Also the bar button and a quick settings tile. |
| Configured in | [Keyboard](settings/system.md#keyboard) (`osk.pinnedOnStartup`) |

## Cheat sheet

| | |
|---|---|
| What it shows | Two tabs: **Keybinds** (read from your Hyprland configuration) and **Elements** (a periodic table). |
| Open or close | IPC `cheatsheet`: `toggle`, `open`, `close`. Shortcuts `cheatsheetToggle`, `cheatsheetOpen`, `cheatsheetClose`. |
| Configured in | [Buttons > Cheat sheet](settings/infinity-suite.md#buttons) |

## Overlay

| | |
|---|---|
| What it shows | A layer above your windows with floating widgets: **crosshair**, **FPS limiter**, **floating image**, **recorder**, **resources**, **notes**, **volume mixer**. A taskbar switches widgets on and off. |
| Open or close | IPC `overlay`: `toggle`. Shortcut `overlayToggle`. |
| Configured in | [Tools > Overlay](settings/infinity-suite.md#tools-overlays-and-tools) (`overlay.*`, `crosshair.code`) |

## Region selector and screenshots

| | |
|---|---|
| What it shows | A full-screen selection tool. Drag a rectangle or draw a circle (Circle to Search). It hints windows, layers and image regions. |
| Open or close | IPC `region`: `screenshot`, `search`, `ocr`, `record`, `recordWithSound`. Shortcuts `regionScreenshot`, `regionSearch`, `regionOcr`, `regionRecord`, `regionRecordWithSound`. Also the bar's screen snip button and the quick settings tile. |
| Results | Screenshot: copied to the clipboard, and saved when `screenSnip.savePath` is set. Search: the cropped picture is **uploaded to a public file host and opened in the search engine** (see below). OCR: recognised text copied. Record: saved in `screenRecord.savePath`. |
| Configured in | [Tools > Region selector](settings/infinity-suite.md#tools-overlays-and-tools); save paths in [Services](settings/infinity-suite.md#services) |

Tools used: `grim`, `magick`, `wl-copy`, `tesseract`, `swappy` or `satty`, `wf-recorder`, `curl`, `jq`. Image search uploads to `uguu.se`; do not use it for private content.

## Screen translator

| | |
|---|---|
| What it shows | Translates the text on the screen in place, using the Google Cloud Translation service. You paste a service account key into the panel the first time. The screen content is sent to Google. |
| Open | IPC `screenTranslator`: `translate`. Shortcut `screenTranslate` ("Translates screen content"). |

## Edge light

| | |
|---|---|
| What it shows | A light around the screen edge when a notification arrives. Off by default. |
| Open | IPC `edgeLight`: `trigger` (only while the feature is enabled). |
| Configured in | [Edge light](settings/infinity-suite.md#edge-light); see [edge light](features/edge-light.md) |

## Authentication dialog

The shell is a polkit agent. A full-screen dialog asks for your password when a program needs authorisation, and offers fingerprint ("Touch the fingerprint sensor") when `fprintd` has a fingerprint. No command.

## Screen corners

Rounded fake screen corners (`appearance.fakeScreenRounding`) and the hot corners that open the sidebars (`sidebar.cornerOpen.*`, with scrolling for brightness and volume). Configured in [QS Panel](settings/infinity-suite.md#qs-panel) and [Shell quick options](settings/wallpaper-and-style.md#shell-quick-options).

## Settings app, Phone Hub, Theme store

- **Settings** opens from the quick settings panel or with `qs -p <shell folder>/settings.qml`. See [Settings](settings/index.md).
- **Phone Hub** opens with `qs -p <shell folder>/phonehub.qml` or `scripts/phonehub/toggle.sh`. See [Phone Hub](features/phone-hub.md).
- **Theme store** is inside Settings. See [theme store](theme-store.md).

## The Windows-style panel family (start menu)

`panelFamily` selects which set of panels loads: `ii` (the desktop described above, default) or `waffle`, a Windows-style alternative with a bottom bar, a **start menu**, an action centre, a notification centre and a task view. Cycle between them with:

```
qs -c infinityx ipc call panelFamily cycle
```

or the shortcut `panelFamilyCycle` ("Cycles panel family"). In the `waffle` family the IPC target `search` opens the start menu (`toggle`, `open`, `close`, `toggleReleaseInterrupt`) and `overviewWorkspacesToggle` opens the task view. The same shortcut names drive the sidebars (`sidebarLeftToggle` opens the action centre, `sidebarRightToggle` the notification centre), `session*` and `region*`. The options are the `waffles.*` and `launcher.*` keys of the [reference](configuration.md#waffles-waffles). Most of this documentation describes the `ii` family.

## All IPC targets

Call as `qs -c infinityx ipc call <target> <function> [args]`.

| Target | Functions |
|---|---|
| `bar` | `toggle`, `close`, `open` |
| `brightness` | `increment`, `decrement` |
| `cheatsheet` | `toggle`, `close`, `open` |
| `cliphistService` | `update` |
| `edgeLight` | `trigger` |
| `fan` | `cycle`, `set(id: string)`, `get` |
| `lock` | `activate`, `focus` |
| `mediaControls` | `toggle`, `close`, `open` |
| `mpris` | `pauseAll`, `playPause`, `previous`, `next` |
| `osdVolume` | `trigger`, `hide`, `toggle`, `showIndicator(id: string)` |
| `osk` | `toggle`, `close`, `open` |
| `overlay` | `toggle` |
| `panelFamily` | `cycle` |
| `region` | `screenshot`, `search`, `ocr`, `record`, `recordWithSound` |
| `screenTranslator` | `translate` |
| `search` | `toggle`, `workspacesToggle`, `close`, `open`, `toggleReleaseInterrupt`, `clipboardToggle` |
| `session` | `toggle`, `close`, `open` |
| `sidebarLeft` | `toggle`, `close`, `open` |
| `sidebarRight` | `toggle`, `close`, `open` |
| `theme` | `toggleLightDark` |
| `wallpaperSelector` | `toggle`, `random` |
| `wallpapers` | `apply(path: string)` |

The Windows-style family also registers `osd` (`trigger`) in place of `osdVolume`.

## All global shortcuts

Bind with `global, quickshell:<name>` in Hyprland.

| Name | Description |
|---|---|
| `barToggle`, `barOpen`, `barClose` | Toggle, open, close the bar |
| `brightnessIncrease`, `brightnessDecrease` | Increase, decrease brightness |
| `cheatsheetToggle`, `cheatsheetOpen`, `cheatsheetClose` | Cheat sheet |
| `dndToggle` | Toggles Do Not Disturb and shows it on the OSD |
| `fanCycle` | Cycles the fan profile (Silent, Normal, Fast, Ultra) and shows it on the OSD |
| `lock` | Locks the screen |
| `lockFocus` | Re-focuses the lock screen |
| `mediaControlsToggle`, `mediaControlsOpen`, `mediaControlsClose` | Media controls |
| `osdVolumeTrigger`, `osdVolumeHide` | Show or hide the volume OSD |
| `oskToggle`, `oskOpen`, `oskClose` | On-screen keyboard |
| `overlayToggle` | Toggles the overlay |
| `overviewWorkspacesToggle`, `overviewWorkspacesClose` | Toggles or closes the overview |
| `overviewClipboardToggle`, `overviewEmojiToggle` | Clipboard or emoji query in the overview |
| `panelFamilyCycle` | Cycles the panel family |
| `regionScreenshot`, `regionSearch`, `regionOcr`, `regionRecord`, `regionRecordWithSound` | Region selector actions |
| `screenTranslate` | Translates screen content |
| `searchToggle` | Toggles search on press |
| `searchToggleRelease` | Toggles search on release |
| `searchToggleReleaseInterrupt` | Interrupts the possibility of search being toggled on release |
| `sessionToggle`, `sessionOpen`, `sessionClose` | Session screen |
| `sidebarLeftToggle`, `sidebarLeftOpen`, `sidebarLeftClose` | Left sidebar |
| `sidebarLeftToggleDetach` | Detach the left sidebar into a window, or attach it back |
| `sidebarRightToggle`, `sidebarRightOpen`, `sidebarRightClose` | Right sidebar |
| `toggleLightDark` | Toggles between dark theme and light theme |
| `wallpaperSelectorToggle`, `wallpaperSelectorRandom` | Toggle the wallpaper selector, select a random wallpaper in the current folder |
| `workspaceNumber` | Hold to show workspace numbers, release to show icons |

`osdTrigger` ("Triggers OSD display") exists only in the Windows-style family.
