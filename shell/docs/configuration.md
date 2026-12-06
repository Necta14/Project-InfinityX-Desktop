# Configuration

Every setting of the shell lives in one JSON file. The Settings app is a front end for it. This page explains the file and lists every option.

## Contents

- [The file](#the-file)
- [How the shell and the Settings app write it](#how-the-shell-and-the-settings-app-write-it)
- [Editing it by hand](#editing-it-by-hand)
- [Resetting](#resetting)
- [Other files the shell keeps](#other-files-the-shell-keeps)
- [Reading the reference](#reading-the-reference)
- [Option reference](#option-reference)

## The file

| | |
|---|---|
| Path | `~/.config/infinityx/config.json` (follows `XDG_CONFIG_HOME`) |
| Format | JSON, no comments. Nested objects mirror the dotted key paths used in these docs: `bar.cornerStyle` is `{ "bar": { "cornerStyle": 1 } }`. |
| Created | On first start, with every option at its default. |
| Shortcut | **Settings > System > Shell > Open the shell config file**, or the pencil button of the Settings window (right-click copies the path). |

You only need the keys you change. A missing key means the default.

## How the shell and the Settings app write it

The shell (`modules/common/Config.qml`) holds all options as typed properties with defaults and reads and writes the file through one JSON adapter.

- It **watches the file**. When you edit it, the change is picked up after about 50 ms and the shell reacts at once, with no restart.
- When an option changes in the shell (a toggle in the Settings app, a drag of the desktop clock, the quick settings editor), the shell **writes the whole file** back after about 50 ms.
- The Settings app is a separate process. It reads and writes the same file, and both sides see each other's changes through the file watcher.
- Some actions do not use the file: Night Light state, Do Not Disturb, the colour mode and several runtime states are kept elsewhere (see below).
- Programs can also set a value with `Config.setNestedValue("a.b.c", value)` inside the shell; values that look like booleans or numbers are converted.

## Editing it by hand

- Use the exact key names and types of the reference below. A value of the wrong type may be ignored or replaced by the default.
- The shell rewrites the file from its own option list, so keys it does not know may be dropped the next time it writes. Keep your own notes elsewhere.
- Invalid JSON cannot be loaded. If the shell stops reacting to your edits, check [the log](troubleshooting.md#reading-the-shell-log) and fix the file.
- Make a copy before a large edit.

## Resetting

- **One area.** Settings > System > Reset options > **Reset Settings style** resets only the look of the Settings app.
- **Everything.** Settings > System > Reset options > **Reset shell settings** moves `config.json` aside as `config.json.bak-reset-<timestamp>` and the shell starts again from the defaults after a restart.
- **By hand.** Stop the shell (`qs -c infinityx kill`), move or delete the file, start it again (`qs -c infinityx -d`).
- **One option.** Delete its key from the file.

## Other files the shell keeps

| Path | Content |
|---|---|
| `~/.local/state/quickshell/user/` | Runtime state: to-do list, notes, first-run marker, theme store snapshot, AI chats, generated colours (`generated/colors.json`). |
| `~/.local/state/quickshell/states.json` | Persistent UI state: open overlay widgets, sidebar tab, last AI model. |
| `~/.cache/quickshell/` | Caches: thumbnails, notification list, theme store downloads. |
| `~/.local/share/infinityx/` | Installed theme packs and animated wallpaper packs. |
| `~/.config/infinityx/actions/` | Your own search actions (scripts). |
| `~/.config/infinityx/ai/prompts/` | Your own AI prompts. |

## Reading the reference

- **Key** is the dotted path inside `config.json`.
- **Type** is the QML type: `bool`, `int`, `real`, `string`, `list<...>`.
- **Default** is the value in `Config.qml`. "see source" marks long values (a prompt, a list of objects); read them in the file.
- **Settings** says where the Settings app shows the option, as `page > section > row` (home rows and Infinity Suite pages), or "config.json only" when no row edits it.
- Numeric options that the Settings app shows as percentages may be stored as fractions (for example `overview.scale` 0.18 is 18 %).

## Option reference

- [Panel family](#panel-family-panelfamily)
- [Policies](#policies-policies)
- [AI](#ai-ai)
- [Appearance](#appearance-appearance)
- [Audio](#audio-audio)
- [Apps](#apps-apps)
- [Background](#background-background)
- [Bar](#bar-bar)
- [Battery](#battery-battery)
- [Calendar](#calendar-calendar)
- [Cheat sheet](#cheat-sheet-cheatsheet)
- [Conflict killer](#conflict-killer-conflictkiller)
- [Crosshair](#crosshair-crosshair)
- [Dock](#dock-dock)
- [Edge light](#edge-light-edgelight)
- [Interactions](#interactions-interactions)
- [Language](#language-language)
- [Launcher](#launcher-launcher)
- [Light](#light-light)
- [Lock screen](#lock-screen-lock)
- [Media](#media-media)
- [Networking](#networking-networking)
- [Notifications](#notifications-notifications)
- [On-screen display](#on-screen-display-osd)
- [On-screen keyboard](#on-screen-keyboard-osk)
- [Overlay](#overlay-overlay)
- [Overview](#overview-overview)
- [Region selector](#region-selector-regionselector)
- [Resources](#resources-resources)
- [System tray](#system-tray-tray)
- [Music recognition](#music-recognition-musicrecognition)
- [Search](#search-search)
- [Sidebars](#sidebars-sidebar)
- [Screen recording](#screen-recording-screenrecord)
- [Screenshots](#screenshots-screensnip)
- [Sounds](#sounds-sounds)
- [Theme store](#theme-store-themestore)
- [Time](#time-time)
- [Updates](#updates-updates)
- [Wallpaper selector](#wallpaper-selector-wallpaperselector)
- [Windows](#windows-windows)
- [Hacks](#hacks-hacks)
- [Work safety](#work-safety-worksafety)
- [Waffles](#waffles-waffles)

### Panel family (`panelFamily`)

Which set of panels the shell loads.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `panelFamily` | string | `"ii"` | Panel family to load: `ii` (the Android-style desktop this documentation describes) or `waffle` (a Windows-style alternative). Can be cycled with the `panelFamily` IPC target. | config.json only |

### Policies (`policies`)

Which optional sidebar features are allowed.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `policies.ai` | int | `1` | 0 = no AI chat, 1 = allowed, 2 = local models only. | Infinity Suite > Misc > General > Policies > AI |
| `policies.weeb` | int | `1` | 0 = no anime tab, 1 = anime tab shown, 2 = anime tab hidden until you ask for it. | Infinity Suite > Misc > General > Policies > Weeb |

### AI (`ai`)

The AI chat of the left sidebar.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `ai.systemPrompt` | string | see source | System prompt sent to the AI model. Placeholders `{DISTRO}`, `{DE}`, `{DATETIME}`, `{WINDOWCLASS}` are filled in. | Infinity Suite > Misc > Services > AI > System prompt |
| `ai.tool` | string | `"functions"` | Tool mode of the AI chat: `search`, `functions` or `none`. | config.json only |
| `ai.extraModels` | list<var> | see source | Extra AI models, a list of objects (`name`, `model`, `endpoint`, `api_format`, `key_id`, `requires_key`, ...). The default entry is an example. | config.json only |

### Appearance (`appearance`)

Fonts, transparency, colour generation, icons and the look of the Settings app.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `appearance.extraBackgroundTint` | bool | `true` | Adds a slight tint to the background layer. | config.json only |
| `appearance.fakeScreenRounding` | int | `2` | Draws rounded screen corners: 0 = never, 1 = always, 2 = when no window is fullscreen. | Wallpaper & style > Shell quick options > Bar & screen > Screen round corner |
| `appearance.fonts.main` | string | `"Google Sans Flex"` | Font for general interface text. | Themes > Font style > Main font |
| `appearance.fonts.numbers` | string | `"Google Sans Flex"` | Font for numbers. | Themes > Font style > Numbers font |
| `appearance.fonts.title` | string | `"Google Sans Flex"` | Font for headings and titles. | Themes > Font style > Title font |
| `appearance.fonts.iconNerd` | string | `"JetBrains Mono NF"` | Font used for Nerd Font icons. | Themes > Font style > Nerd font icons |
| `appearance.fonts.monospace` | string | `"JetBrains Mono NF"` | Font for code and terminals. | Themes > Font style > Monospace font |
| `appearance.fonts.reading` | string | `"Readex Pro"` | Font for long text blocks. | Themes > Font style > Reading font |
| `appearance.fonts.expressive` | string | `"Space Grotesk"` | Font for decorative text. | Themes > Font style > Expressive font |
| `appearance.transparency.enable` | bool | `false` | See-through panels and windows. | Wallpaper & style > Colors > Options > Transparency |
| `appearance.transparency.automatic` | bool | `true` | Choose the transparency values automatically from the wallpaper. | config.json only |
| `appearance.transparency.backgroundTransparency` | real | `0.11` | Background transparency (0 to 1), used when `automatic` is off. | config.json only |
| `appearance.transparency.contentTransparency` | real | `0.57` | Content transparency (0 to 1), used when `automatic` is off. | config.json only |
| `appearance.wallpaperTheming.enableAppsAndShell` | bool | `true` | Colour the shell and GTK apps from the wallpaper. | Infinity Suite > Misc > Advanced > Color generation > Shell & utilities |
| `appearance.wallpaperTheming.enableQtApps` | bool | `true` | Also colour Qt and KDE apps. Needs `enableAppsAndShell`. | Infinity Suite > Misc > Advanced > Color generation > Qt apps |
| `appearance.wallpaperTheming.enableTerminal` | bool | `true` | Colour the terminal. Needs `enableAppsAndShell`. | Infinity Suite > Misc > Advanced > Color generation > Terminal |
| `appearance.wallpaperTheming.terminalGenerationProps.harmony` | real | `0.6` | How strongly terminal colours are pulled toward the wallpaper colour (0 to 1). | Infinity Suite > Misc > Advanced > Color generation > Terminal: Harmony (%) |
| `appearance.wallpaperTheming.terminalGenerationProps.harmonizeThreshold` | real | `100` | Hue distance threshold for terminal colour harmonising. | Infinity Suite > Misc > Advanced > Color generation > Terminal: Harmonize threshold |
| `appearance.wallpaperTheming.terminalGenerationProps.termFgBoost` | real | `0.35` | Extra contrast added to the terminal foreground (0 to 1). | Infinity Suite > Misc > Advanced > Color generation > Terminal: Foreground boost (%) |
| `appearance.wallpaperTheming.terminalGenerationProps.forceDarkMode` | bool | `false` | Always generate a dark terminal palette. Ignored when terminal theming is off. | Infinity Suite > Misc > Advanced > Color generation > Force dark mode in terminal |
| `appearance.palette.type` | string | `"auto"` | Colour scheme type (Material You variant). `auto` picks one from the wallpaper. | Wallpaper & style > Shell quick options > Wallpaper & Colors |
| `appearance.palette.accentColor` | string | `""` | Fixed accent colour as `#rrggbb`. Empty = colours come from the wallpaper. Choosing a wallpaper clears it. | config.json only |
| `appearance.themedIcons.enable` | bool | `true` | Android-style themed app icons: a single-colour glyph on a tinted container. | config.json only |
| `appearance.themedIcons.shape` | string | `"circle"` | Container shape of themed icons: `circle` or `squircle`. | config.json only |
| `appearance.settingsBadges` | bool | `true` | Coloured category badges in the Settings app. | config.json only |
| `appearance.settingsRowIcons` | bool | `false` | Leading icons on switch and slider rows of the Settings pages. | config.json only |
| `appearance.settingsStyle.greetings` | bool | `true` | Random, time-based greetings above the Settings search bar. | Infinity Suite > Themes > Settings style > General > Show random contextual messages |
| `appearance.settingsStyle.header` | bool | `true` | Wallpaper banner with the device name under the search bar. | Infinity Suite > Themes > Settings style > General > Show animated settings header |
| `appearance.settingsStyle.headerBlur` | bool | `false` | Blurs the banner. Also toggled by a long press or right click on it. | SettingsHome |
| `appearance.settingsStyle.iconStyle` | int | `0` | Category icon style: 0 solid, 1 gradient, 2 alpha, 3 accent outline, 4 solid outline, 5 no background, 6 disabled. | config.json only |
| `appearance.settingsStyle.iconCorner` | int | `0` | Category icon corners: 0 round, 1 squarish. | config.json only |
| `appearance.settingsStyle.iconRandomColors` | bool | `false` | Random colour for each category icon. | Infinity Suite > Themes > Settings style > Icons style > Random colors for settings icons |
| `appearance.settingsStyle.motion` | bool | `true` | Page transitions, list fade-in and springy overscroll in the Settings app. | Infinity Suite > Themes > Settings style > General > Animations |
| `appearance.settingsStyle.displayName` | string | `""` | Name used in the greetings. Empty = the full name of your account. | Infinity Suite > Themes > Settings style > Profile > Empty: the full name of your account |
| `appearance.settingsStyle.avatarPath` | string | `""` | Picture next to the search bar. Empty = `~/.face` when it exists. | Infinity Suite > Themes > Settings style |

### Audio (`audio`)

Volume protection.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `audio.protection.enable` | bool | `false` | Limits sudden volume jumps and the maximum volume. | Infinity Suite > Misc > General > Audio > Earbang protection |
| `audio.protection.maxAllowedIncrease` | real | `10` | Largest volume step (in %) allowed at once. | Infinity Suite > Misc > General > Audio > Max allowed increase |
| `audio.protection.maxAllowed` | real | `99` | Highest volume (in %) allowed. | Infinity Suite > Misc > General > Audio > Volume limit |

### Apps (`apps`)

Commands the shell runs for its own actions. Each value is a command line.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `apps.bluetooth` | string | `"kcmshell6 kcm_bluetooth"` | Command that opens the Bluetooth settings (used by the quick settings panel). | config.json only |
| `apps.changePassword` | string | `"kitty -1 --hold=yes fish -i -c 'passwd'"` | Command that changes your account password. | config.json only |
| `apps.network` | string | `"kcmshell6 kcm_networkmanagement"` | Command that opens the network settings. | config.json only |
| `apps.manageUser` | string | `"kcmshell6 kcm_users"` | Command that opens the user account settings. | config.json only |
| `apps.networkEthernet` | string | `"kcmshell6 kcm_networkmanagement"` | Command that opens the Ethernet settings. | config.json only |
| `apps.taskManager` | string | `"plasma-systemmonitor --page-name Processes"` | Command that opens the task manager. | config.json only |
| `apps.terminal` | string | `"kitty -1"` | Terminal command used by shell actions. | DefaultAppsConfig |
| `apps.update` | string | `"kitty -1 --hold=yes fish -i -c 'pkexec pacman -Syu'"` | Command that runs the system update. | config.json only |
| `apps.volumeMixer` | string | see source | Command that opens the volume mixer (first available of the listed ones). | config.json only |

### Background (`background`)

Wallpaper, desktop widgets, animated wallpaper and parallax.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `background.widgets.clock.enable` | bool | `true` | Shows the clock widget on the desktop. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Enable |
| `background.widgets.clock.showOnlyWhenLocked` | bool | `false` | Shows the clock only on the lock screen. | Desktop clock & widgets > Widget: Clock > Show only when locked |
| `background.widgets.clock.placementStrategy` | string | `"leastBusy"` | `free` (you drag it), `leastBusy` or `mostBusy` (the shell picks the calmest or busiest area of the wallpaper). | Infinity Suite > Desktop clock & widgets > Widget: Clock > Enable |
| `background.widgets.clock.x` | real | `100` | Horizontal position in pixels when `placementStrategy` is `free`. | config.json only |
| `background.widgets.clock.y` | real | `100` | Vertical position in pixels when `placementStrategy` is `free`. | config.json only |
| `background.widgets.clock.style` | string | `"cookie"` | Desktop clock style id (`cookie`, `digital`, `android`, `tallstack`, `thinleft`, `overlap`, `outline`, `datefirst`, `capsules`, `compact`, `seconds`). | Infinity Suite > Desktop clock & widgets > Widget: Clock > Preferred wallpaper zoom (%) |
| `background.widgets.clock.styleLocked` | string | `"android"` | Lock screen clock style id (same ids, except `compact` and `seconds`). | Infinity Suite > Desktop clock & widgets > Widget: Clock > Preferred wallpaper zoom (%) |
| `background.widgets.clock.cookie.aiStyling` | bool | `false` | Let Gemini pick a cookie clock preset from the wallpaper (needs a Gemini API key). | Infinity Suite > Desktop clock & widgets > Widget: Clock > Auto styling with Gemini |
| `background.widgets.clock.cookie.sides` | int | `14` | Number of sides of the cookie shape. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Sides |
| `background.widgets.clock.cookie.dialNumberStyle` | string | `"full"` | Dial: `dots`, `numbers`, `full` or `none`. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Constantly rotate |
| `background.widgets.clock.cookie.hourHandStyle` | string | `"fill"` | Hour hand: `classic`, `fill`, `hollow` or `hide`. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Hour hand |
| `background.widgets.clock.cookie.minuteHandStyle` | string | `"medium"` | Minute hand: `classic`, `thin`, `medium`, `bold` or `hide`. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Minute hand |
| `background.widgets.clock.cookie.secondHandStyle` | string | `"dot"` | Second hand: `dot`, `line`, `classic` or `hide`. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Second hand |
| `background.widgets.clock.cookie.dateStyle` | string | `"bubble"` | Date: `border`, `rect`, `bubble` or `hide`. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Date style |
| `background.widgets.clock.cookie.timeIndicators` | bool | `true` | Digits in the middle of the dial. Not with the `numbers` dial. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Digits in the middle |
| `background.widgets.clock.cookie.hourMarks` | bool | `false` | Hour marks. Only with the `dots` or `full` dial. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Hour marks |
| `background.widgets.clock.cookie.dateInClock` | bool | `true` | Draws the date inside the clock. | config.json only |
| `background.widgets.clock.cookie.constantlyRotate` | bool | `false` | Rotates the cookie all the time. Expensive on weak GPUs. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Constantly rotate |
| `background.widgets.clock.cookie.useSineCookie` | bool | `false` | Older sine-wave cookie shape: softer, less dramatic morphing. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Use old sine wave cookie implementation |
| `background.widgets.clock.digital.adaptiveAlignment` | bool | `true` | Aligns date and quote left, centre or right depending on the clock position. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Use adaptive alignment |
| `background.widgets.clock.digital.showDate` | bool | `true` | Shows the date below the digital clock. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Show date |
| `background.widgets.clock.digital.animateChange` | bool | `true` | Animates digit changes. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Animate time change |
| `background.widgets.clock.digital.vertical` | bool | `false` | Stacks hours and minutes vertically. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Vertical |
| `background.widgets.clock.digital.font.family` | string | `"Google Sans Flex"` | Font family of the digital clock. | Desktop clock & widgets > Widget: Clock > Digital clock settings > Font family |
| `background.widgets.clock.digital.font.weight` | real | `350` | Font weight. | Desktop clock & widgets > Widget: Clock > Digital clock settings > Font weight |
| `background.widgets.clock.digital.font.width` | real | `100` | Font width axis (only for variable fonts such as Google Sans Flex). | Desktop clock & widgets > Widget: Clock > Digital clock settings > Font width |
| `background.widgets.clock.digital.font.size` | real | `90` | Font size. | Desktop clock & widgets > Widget: Clock > Digital clock settings > Font size |
| `background.widgets.clock.digital.font.roundness` | real | `0` | Font roundness axis (only for fonts that have it). | Desktop clock & widgets > Widget: Clock > Digital clock settings > Font roundness |
| `background.widgets.clock.custom.color` | string | `"primary"` | Accent colour of the extra clock styles: `primary`, `secondary`, `tertiary`, `neutral`. | config.json only |
| `background.widgets.clock.custom.twoTone` | bool | `true` | Draws the minutes in the tertiary accent. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Two-tone clock (minutes in the tertiary accent) |
| `background.widgets.clock.custom.size` | real | `1.0` | Scale factor of the extra clock styles on the desktop. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Two-tone clock (minutes in the tertiary accent) |
| `background.widgets.clock.quote.enable` | bool | `false` | Shows a quote under the clock. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Enable |
| `background.widgets.clock.quote.text` | string | `""` | The quote text. | Infinity Suite > Desktop clock & widgets > Widget: Clock > Quote |
| `background.widgets.weather.enable` | bool | `false` | Shows the weather widget on the desktop. | Infinity Suite > Desktop clock & widgets > Widget: Weather > Enable |
| `background.widgets.weather.placementStrategy` | string | `"free"` | `free`, `leastBusy` or `mostBusy`, like the clock. | Infinity Suite > Desktop clock & widgets > Widget: Weather > Enable |
| `background.widgets.weather.x` | real | `400` | Horizontal position when `placementStrategy` is `free`. | config.json only |
| `background.widgets.weather.y` | real | `100` | Vertical position when `placementStrategy` is `free`. | config.json only |
| `background.wallpaperPath` | string | `""` | Path of the current wallpaper. Set by the wallpaper picker and `switchwall.sh`. | config.json only |
| `background.thumbnailPath` | string | `""` | Path of the current wallpaper's thumbnail. Set automatically. | config.json only |
| `background.hideWhenFullscreen` | bool | `true` | Hides the wallpaper layer while a fullscreen window is on the workspace. | config.json only |
| `background.animatedLayers.enable` | bool | `false` | Plays animated wallpaper packs. See [animated wallpapers](animated-wallpapers.md). | Infinity Suite > Desktop clock & widgets > Animated wallpaper > Animate wallpaper packs |
| `background.animatedLayers.speed` | int | `50` | Animation speed in percent; 100 = waves of about ten seconds. | Infinity Suite > Desktop clock & widgets > Animated wallpaper > Speed (%) |
| `background.animatedLayers.amount` | int | `100` | How far the layers move, in percent. | Infinity Suite > Desktop clock & widgets > Animated wallpaper > Movement (%) |
| `background.animatedLayers.fps` | int | `30` | Frame rate of the animation. | Infinity Suite > Desktop clock & widgets > Animated wallpaper > Frames per second |
| `background.animatedLayers.pauseOnBattery` | bool | `false` | Keeps the wallpaper still while the laptop is unplugged. | Infinity Suite > Desktop clock & widgets > Animated wallpaper > Pause on battery |
| `background.parallax.vertical` | bool | `false` | Parallax also moves the wallpaper vertically. | Infinity Suite > Desktop clock & widgets > Parallax > Vertical |
| `background.parallax.autoVertical` | bool | `false` | Uses vertical parallax automatically when the wallpaper is taller than wide. | config.json only |
| `background.parallax.enableWorkspace` | bool | `false` | The wallpaper shifts with the active workspace. | Infinity Suite > Desktop clock & widgets > Parallax > Depends on workspace |
| `background.parallax.workspaceZoom` | real | `1.07` | Wallpaper zoom relative to its size (1.07 = 7 % larger); `Preferred wallpaper zoom` in Settings shows it as a percentage. | Infinity Suite > Desktop clock & widgets > Parallax > Preferred wallpaper zoom (%) |
| `background.parallax.enableSidebar` | bool | `false` | The wallpaper shifts when a sidebar opens. | Infinity Suite > Desktop clock & widgets > Parallax > Depends on sidebars |
| `background.parallax.widgetsFactor` | real | `1.2` | How much desktop widgets move relative to the wallpaper. | config.json only |

### Bar (`bar`)

The top (or bottom, left, right) bar.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `bar.showActiveWindow` | bool | `false` | Shows the app name and window title at the left of the bar. | config.json only |
| `bar.autoHide.enable` | bool | `false` | Hides the bar until you move the pointer to its screen edge. | Infinity Suite > Statusbar > Positioning > Automatically hide |
| `bar.autoHide.hoverRegionWidth` | int | `2` | Width in pixels of the edge strip that reveals the bar. | config.json only |
| `bar.autoHide.pushWindows` | bool | `false` | Windows make room for the bar while it is shown. | config.json only |
| `bar.autoHide.showWhenPressingSuper.enable` | bool | `true` | Reveals the hidden bar while you hold Super. | config.json only |
| `bar.autoHide.showWhenPressingSuper.delay` | int | `140` | Delay in milliseconds before the bar appears. | config.json only |
| `bar.bottom` | bool | `false` | Puts the bar at the bottom instead of the top. | Infinity Suite > Statusbar > Positioning > Bar position |
| `bar.cornerStyle` | int | `0` | 0 Hug (follows the screen corners), 1 Float, 2 Plain rectangle. | Infinity Suite > Statusbar > Positioning > Corner style |
| `bar.floatStyleShadow` | bool | `true` | Shadow behind the bar when `cornerStyle` is 1 (Float). | config.json only |
| `bar.borderless` | bool | `false` | `true` = no grouping pills (line-separated items). | Infinity Suite > Statusbar > Positioning > Group style |
| `bar.topLeftIcon` | string | `"infinity"` | Icon at the left end of the bar: `distro`, or the name of an icon in the shell's `assets/icons` folder (default `infinity`). | config.json only |
| `bar.showBackground` | bool | `true` | Draws the bar background. | config.json only |
| `bar.verbose` | bool | `true` | Wider centre section that also shows the date. | config.json only |
| `bar.vertical` | bool | `false` | Vertical bar. With `bottom` = false it sits at the left edge, with `bottom` = true at the right edge. | Infinity Suite > Statusbar > Positioning > Bar position |
| `bar.resources.alwaysShowSwap` | bool | `true` | Always shows the swap meter. | config.json only |
| `bar.resources.alwaysShowCpu` | bool | `true` | Always shows the CPU meter. | config.json only |
| `bar.resources.memoryWarningThreshold` | int | `95` | Memory usage in percent that turns the meter into a warning. | config.json only |
| `bar.resources.swapWarningThreshold` | int | `85` | Swap usage in percent that turns the meter into a warning. | config.json only |
| `bar.resources.cpuWarningThreshold` | int | `90` | CPU usage in percent that turns the meter into a warning. | config.json only |
| `bar.screenList` | list<string> | `[]` | Names of the monitors that show the bar, such as `eDP-1` (see `hyprctl monitors`). Empty = all monitors. | config.json only |
| `bar.utilButtons.showScreenSnip` | bool | `true` | Screen snip button. | Infinity Suite > Statusbar > Utility buttons > Screen snip |
| `bar.utilButtons.showColorPicker` | bool | `false` | Colour picker button. | Infinity Suite > Statusbar > Utility buttons > Color picker |
| `bar.utilButtons.showMicToggle` | bool | `false` | Microphone mute button. | Infinity Suite > Statusbar > Utility buttons > Mic toggle |
| `bar.utilButtons.showKeyboardToggle` | bool | `true` | On-screen keyboard button. | Infinity Suite > Statusbar > Utility buttons > Keyboard toggle |
| `bar.utilButtons.showDarkModeToggle` | bool | `true` | Dark/light mode button. | Infinity Suite > Statusbar > Utility buttons > Dark/Light toggle |
| `bar.utilButtons.showPerformanceProfileToggle` | bool | `false` | Performance profile button. | Infinity Suite > Statusbar > Utility buttons > Performance Profile toggle |
| `bar.utilButtons.showScreenRecord` | bool | `false` | Screen record button. | Infinity Suite > Statusbar > Utility buttons > Record |
| `bar.workspaces.monochromeIcons` | bool | `true` | Tints the app icons on workspaces. | Infinity Suite > Statusbar > Workspaces > Tint app icons |
| `bar.workspaces.shown` | int | `10` | Number of workspaces shown. | Infinity Suite > Statusbar > Workspaces > Workspaces shown |
| `bar.workspaces.showAppIcons` | bool | `true` | Shows app icons on the workspace indicator. | Infinity Suite > Statusbar > Workspaces > Show app icons |
| `bar.workspaces.alwaysShowNumbers` | bool | `false` | Always shows workspace numbers. | Infinity Suite > Statusbar > Workspaces > Always show numbers |
| `bar.workspaces.showNumberDelay` | int | `300` | Delay in milliseconds before numbers appear while you hold Super. | Infinity Suite > Statusbar > Workspaces > Number show delay when pressing Super (ms) |
| `bar.workspaces.numberMap` | list<string> | `["1", "2"]` | Characters shown instead of digits. The Settings page offers Normal, Han characters and Roman numerals. | Infinity Suite > Statusbar > Workspaces > Number style |
| `bar.workspaces.useNerdFont` | bool | `false` | Draws workspace numbers with the Nerd Font. | config.json only |
| `bar.weather.enable` | bool | `false` | Shows the weather in the bar. | Infinity Suite > Statusbar > Weather > Enable |
| `bar.weather.enableGPS` | bool | `true` | Finds your location with GPS instead of using `city`. | Infinity Suite > Misc > Services > Weather > Enable GPS based location |
| `bar.weather.city` | string | `""` | City name, used when `enableGPS` is off. | Infinity Suite > Misc > Services > Weather > City name |
| `bar.weather.useUSCS` | bool | `false` | Fahrenheit and US units instead of metric. | Infinity Suite > Misc > Services > Weather > Fahrenheit unit |
| `bar.weather.fetchInterval` | int | `10` | Minutes between weather updates. | Infinity Suite > Misc > Services > Weather > Polling interval (m) |
| `bar.indicators.notifications.showUnreadCount` | bool | `false` | Shows the number of unread notifications next to the bell. | Infinity Suite > Statusbar > Notifications > Unread indicator: show count |
| `bar.tooltips.clickToShow` | bool | `false` | Bar tooltips open on click instead of on hover. | Infinity Suite > Statusbar > Tooltips > Click to show |
| `bar.networkTraffic.enable` | bool | `false` | Shows live upload and download speed in the bar. See [bar indicators](features/bar-indicators.md). | Infinity Suite > Statusbar > Network traffic monitor > Show in the bar |
| `bar.networkTraffic.mode` | int | `3` | 1 upload only, 2 download only, 3 both. | Infinity Suite > Statusbar > Network traffic monitor > Display mode |
| `bar.networkTraffic.autoHide` | bool | `false` | Hides the monitor while the network is idle. | Infinity Suite > Statusbar > Network traffic monitor > Auto hide |
| `bar.networkTraffic.autoHideThreshold` | int | `0` | Speed in kB/s below which the monitor counts as idle. | Infinity Suite > Statusbar > Network traffic monitor > Auto hide threshold (kB/s) |
| `bar.networkTraffic.units` | int | `4` | 0 kb/s, 1 Mb/s, 2 kB/s, 3 MB/s, 4 automatic (kB/s or MB/s). | Infinity Suite > Statusbar > Network traffic monitor > Traffic measurement units |
| `bar.networkTraffic.refreshInterval` | int | `2` | Seconds between samples. | Infinity Suite > Statusbar > Network traffic monitor > Refresh interval (s) |
| `bar.networkTraffic.hideArrows` | bool | `false` | Hides the up and down arrows. | Infinity Suite > Statusbar > Network traffic monitor > Hide arrows |
| `bar.networkTraffic.layout` | string | `"stacked"` | `stacked` (two lines) or `single`. | Infinity Suite > Statusbar > Network traffic monitor > Layout |
| `bar.batteryBar.enable` | bool | `false` | Thin battery-level line on the edge of the bar. See [bar indicators](features/bar-indicators.md). | Infinity Suite > Statusbar > Battery bar > Enable |
| `bar.batteryBar.thickness` | int | `2` | Thickness in pixels. | Infinity Suite > Statusbar > Battery bar > Thickness (px) |
| `bar.batteryBar.style` | int | `0` | 0 regular, 1 centre-mirrored, 2 reversed. | Infinity Suite > Statusbar > Battery bar > Alignment |
| `bar.batteryBar.blendColors` | bool | `true` | Blends from the empty colour to the full colour with the charge level. | Infinity Suite > Statusbar > Battery bar > Blend colors |
| `bar.batteryBar.blendReverse` | bool | `false` | Blends the other way around the colour wheel. | Infinity Suite > Statusbar > Battery bar > Reverse color direction |
| `bar.batteryBar.color` | string | `"primary"` | Theme colour of the line: `primary`, `secondary`, `tertiary`. | Infinity Suite > Statusbar > Battery bar > Color |
| `bar.batteryBar.lowColor` | string | `"error"` | Theme colour when the battery is low: `error`, `tertiary`, `secondary`. | Infinity Suite > Statusbar > Battery bar > Low battery color |
| `bar.batteryBar.animate` | bool | `true` | Animates the line while charging. | Infinity Suite > Statusbar > Battery bar > Charging animation |
| `bar.batteryBar.customChargingColor` | bool | `true` | Uses `chargingColor` while charging. | Infinity Suite > Statusbar > Battery bar > Custom charging color |
| `bar.batteryBar.chargingColor` | string | `"tertiary"` | Theme colour while charging: `primary`, `secondary`, `tertiary`. | Infinity Suite > Statusbar > Battery bar > Charging color |

### Battery (`battery`)

Warning levels and automatic suspend.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `battery.low` | int | `20` | Battery level in percent for the low warning. | Battery > Battery Saver > When the battery is low > Low battery warning (%) |
| `battery.critical` | int | `5` | Battery level in percent for the critical warning. | Battery > Battery Saver > When the battery is low > Critical battery warning (%) |
| `battery.full` | int | `101` | Level in percent for the battery-full notification. 101 turns it off. | Battery > Battery Saver > When the battery is low > Battery full notification (%) |
| `battery.automaticSuspend` | bool | `true` | Suspends the computer when the battery is almost empty and not charging. | Battery > Battery Saver > When the battery is low > Sleep automatically |
| `battery.suspend` | int | `3` | Battery level in percent at which automatic suspend happens. | Battery > Battery Saver > When the battery is low > Sleep at (%) |

### Calendar (`calendar`)

Calendar locale (used by the Windows-style panel family).

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `calendar.locale` | string | `"en-GB"` | Locale of the calendar widget, such as `en-GB`. | config.json only |

### Cheat sheet (`cheatsheet`)

How the keyboard shortcut sheet draws keys.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `cheatsheet.superKey` | string | `""` | Symbol drawn for the Super key. Empty = default. | Infinity Suite > Buttons > Cheat sheet > Super key symbol |
| `cheatsheet.useMacSymbol` | bool | `false` | macOS-like symbols for modifier keys. | Infinity Suite > Buttons > Cheat sheet > Use macOS-like symbols for mods keys |
| `cheatsheet.splitButtons` | bool | `false` | Draws each key of a combination as its own keycap. | Infinity Suite > Buttons > Cheat sheet > Split buttons |
| `cheatsheet.useMouseSymbol` | bool | `false` | Symbols for mouse buttons and scrolling. | Infinity Suite > Buttons > Cheat sheet > Use symbols for mouse |
| `cheatsheet.useFnSymbol` | bool | `false` | Symbols for function keys. | Infinity Suite > Buttons > Cheat sheet > Use symbols for function keys |
| `cheatsheet.fontSize.key` | int | `Appearance.font.pixelSize.smaller` | Font size of key names. | Infinity Suite > Buttons > Cheat sheet > Keybind font size |
| `cheatsheet.fontSize.comment` | int | `Appearance.font.pixelSize.smaller` | Font size of the descriptions. | Infinity Suite > Buttons > Cheat sheet > Description font size |

### Conflict killer (`conflictKiller`)

Behaviour when another notification daemon or tray is running.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `conflictKiller.autoKillNotificationDaemons` | bool | `false` | Stops other notification daemons without asking. | config.json only |
| `conflictKiller.autoKillTrays` | bool | `false` | Stops other tray programs without asking. | config.json only |

### Crosshair (`crosshair`)

The crosshair overlay widget.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `crosshair.code` | string | `"0;P;d;1;0l;10;0o;2;1b;0"` | Crosshair definition in Valorant's code format. | Infinity Suite > Tools > Overlay: Crosshair > Crosshair code (in Valorant's format) |

### Dock (`dock`)

The dock.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `dock.enable` | bool | `false` | Shows the dock. | Infinity Suite > Navigation > Dock > Enable |
| `dock.monochromeIcons` | bool | `true` | Tints dock icons. | Infinity Suite > Navigation > Dock > Tint app icons |
| `dock.height` | real | `60` | Dock height in pixels. | config.json only |
| `dock.hoverRegionHeight` | real | `2` | Height in pixels of the edge strip that reveals the dock. | config.json only |
| `dock.pinnedOnStartup` | bool | `false` | Keeps the dock visible when the shell starts. | Infinity Suite > Navigation > Dock > Pinned on startup |
| `dock.hoverToReveal` | bool | `true` | Reveals the dock when you hover its edge. When off it appears only on an empty workspace. | Infinity Suite > Navigation > Dock > Hover to reveal |
| `dock.pinnedApps` | list<string> | `[ "org.kde.dolphin", "kitty",]` | Desktop IDs of the pinned apps. | config.json only |
| `dock.ignoredAppRegexes` | list<string> | `[]` | Regular expressions of app IDs the dock hides. | config.json only |

### Edge light (`edgeLight`)

The light that runs around the screen edge for notifications.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `edgeLight.enable` | bool | `false` | Runs a light around the screen edge when a notification arrives. See [edge light](features/edge-light.md). | Infinity Suite > Misc > Edge light > Edge light > Enable |
| `edgeLight.style` | string | `"default"` | `default` (left and right bars) or `rounded` (frame on all sides). | config.json only |
| `edgeLight.effect` | string | `"none"` | `none`, `breathing`, `wave`, `sparkle`, `chase` or `comet`. | config.json only |
| `edgeLight.colorMode` | string | `"accent"` | `accent`, `notification`, `wallpaper`, `rainbow` or `custom`. | config.json only |
| `edgeLight.customColor` | string | `"#ffffff"` | Colour for `custom` mode, such as `#ff4081`. | Infinity Suite > Misc > Edge light > Color > Custom color |
| `edgeLight.pulseCount` | int | `3` | Number of pulses (1 to 5). | Infinity Suite > Misc > Edge light > Look > Pulse count |
| `edgeLight.strokeWidth` | int | `8` | Line width in pixels (2 to 32). | Infinity Suite > Misc > Edge light > Look > Stroke width (px) |
| `edgeLight.cornerRadius` | int | `22` | Corner radius in pixels. Only in the frame style. | Infinity Suite > Misc > Edge light > Look > Corner radius (px) |
| `edgeLight.skipWhenSilent` | bool | `true` | Stays dark while Do Not Disturb is on. | Infinity Suite > Misc > Edge light > When to play > Stay dark in Do Not Disturb |
| `edgeLight.onlyWhenLocked` | bool | `false` | Plays only while the screen is locked. | Infinity Suite > Misc > Edge light > When to play > Only while the screen is locked |
| `edgeLight.overFullscreen` | bool | `true` | Also plays over fullscreen windows. | Infinity Suite > Misc > Edge light > When to play > Also over fullscreen windows |

### Interactions (`interactions`)

Scrolling behaviour and a display workaround.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `interactions.scrolling.fasterTouchpadScroll` | bool | `false` | Faster scrolling with a touchpad. | config.json only |
| `interactions.scrolling.mouseScrollDeltaThreshold` | int | `120` | A wheel delta at or above this value counts as a mouse wheel rather than a touchpad. | config.json only |
| `interactions.scrolling.mouseScrollFactor` | int | `120` | Scroll distance factor for a mouse wheel. | config.json only |
| `interactions.scrolling.touchpadScrollFactor` | int | `450` | Scroll distance factor for a touchpad. | config.json only |
| `interactions.deadPixelWorkaround.enable` | bool | `false` | Extends the bar one pixel past the right or bottom screen edge (workaround for an edge dead pixel). | config.json only |

### Language (`language`)

Interface language and the translator.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `language.ui` | string | `"auto"` | Interface language code (such as `fr_FR`), or `auto` to follow the system locale. | Infinity Suite > Misc > General > Language > Interface Language |
| `language.translator.engine` | string | `"auto"` | Engine for `translate-shell` (`trans -list-engines`). `auto` lets it choose. | config.json only |
| `language.translator.targetLanguage` | string | `"auto"` | Target language of the translator (`trans -list-all`). `auto` = system language. | config.json only |
| `language.translator.sourceLanguage` | string | `"auto"` | Source language of the translator. `auto` detects it. | config.json only |

### Launcher (`launcher`)

Pinned apps of the Windows-style start menu.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `launcher.pinnedApps` | list<string> | `[ "org.kde.dolphin", "kitty", "cmake-gui"]` | Desktop IDs pinned in the Windows-style start menu. | config.json only |

### Light (`light`)

Night Light and anti-flashbang.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `light.night.automatic` | bool | `true` | Turns Night Light on and off by the schedule. | config.json only |
| `light.night.from` | string | `"19:00"` | Night Light start time, `HH:mm`. | config.json only |
| `light.night.to` | string | `"06:30"` | Night Light end time, `HH:mm`. | config.json only |
| `light.night.colorTemperature` | int | `5000` | Colour temperature in kelvin (2500 to 6500 in Settings). Lower is warmer. | config.json only |
| `light.antiFlashbang.enable` | bool | `false` | Dims the screen when a very bright window appears while the dark theme is on. | Display > Appearance > Anti-flashbang |

### Lock screen (`lock`)

The lock screen.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `lock.useHyprlock` | bool | `false` | Uses Hyprlock instead of the built-in lock screen. | Infinity Suite > Lockscreen > Behavior and security > Use Hyprlock (instead of Quickshell) |
| `lock.launchOnStartup` | bool | `false` | Locks the session when the shell starts. | Infinity Suite > Lockscreen > Behavior and security > Launch on startup |
| `lock.blur.enable` | bool | `true` | Blurs the wallpaper on the lock screen. | Infinity Suite > Lockscreen > Appearance > Enable blur |
| `lock.blur.radius` | real | `100` | Blur radius. | config.json only |
| `lock.blur.extraZoom` | real | `1.1` | Extra wallpaper zoom behind the blur (1.1 = 10 %). | Infinity Suite > Lockscreen > Appearance > Extra wallpaper zoom (%) |
| `lock.centerClock` | bool | `true` | Centres the clock on the lock screen. | Infinity Suite > Lockscreen > Appearance > Center clock |
| `lock.showLockedText` | bool | `true` | Shows the "Locked" label. | Infinity Suite > Lockscreen > Appearance > Show "Locked" text |
| `lock.clock.layout` | string | `"stacked"` | Android clock layout: `stacked` (hours over minutes) or `inline`. | config.json only |
| `lock.clock.color` | string | `"primary"` | Clock colour: `primary`, `secondary`, `tertiary`, `neutral`. | config.json only |
| `lock.clock.twoTone` | bool | `true` | Minutes in the tertiary accent. | Infinity Suite > Lockscreen > Clock > Two-tone clock (minutes in the tertiary accent) |
| `lock.clock.size` | real | `1.0` | Clock scale factor. | Infinity Suite > Lockscreen > Clock > Show date above the clock |
| `lock.clock.weight` | int | `650` | Variable font weight (100 to 1000). | Infinity Suite > Lockscreen > Clock > Show date above the clock |
| `lock.clock.position` | string | `"top"` | `top` or `center`. | LockScreenPreview |
| `lock.clock.showDate` | bool | `true` | Shows the date above the clock. | Infinity Suite > Lockscreen > Clock > Show date above the clock |
| `lock.depth.enable` | bool | `false` | Depth effect: the wallpaper's subject is drawn over the clock. Needs `rembg`. | Infinity Suite > Lockscreen > Depth effect > Depth effect (subject in front of the clock) |
| `lock.depth.model` | string | `"u2netp"` | rembg model: `u2netp` (small, fast) or `isnet-general-use` (more accurate, large download). | config.json only |
| `lock.security.unlockKeyring` | bool | `true` | Unlocks the keyring with the password you type. | Infinity Suite > Lockscreen > Behavior and security > Also unlock keyring |
| `lock.security.requirePasswordToPower` | bool | `false` | Asks for the password before power off or restart from the lock screen. | Infinity Suite > Lockscreen > Behavior and security > Require password to power off/restart |
| `lock.security.fingerprint` | bool | `true` | Unlocks with a saved fingerprint (fprintd) when one exists. | Security & privacy > Fingerprint > Use fingerprint for |
| `lock.widgets.weather` | bool | `false` | Weather icon and temperature under the clock. | Infinity Suite > Lockscreen > Widgets > Weather |
| `lock.widgets.battery` | bool | `false` | Battery level under the clock. | Infinity Suite > Lockscreen > Widgets > Battery |
| `lock.widgets.media` | bool | `false` | Title and artist of the active player. | Infinity Suite > Lockscreen > Widgets > Now playing |
| `lock.widgets.agenda` | bool | `false` | Next to-do task, or the long date when there is none. | Infinity Suite > Lockscreen > Widgets > Next task or date |
| `lock.weatherFx.enable` | bool | `false` | Animated weather layer behind the clock. | Infinity Suite > Lockscreen > Weather effects > Weather effects over the wallpaper |
| `lock.weatherFx.intensity` | real | `0.5` | Strength from 0 to 1 (never below 5 %). | Infinity Suite > Lockscreen > Weather effects > Effect |
| `lock.weatherFx.effect` | string | `"auto"` | `auto` (follows the weather), `rain`, `snow`, `fog`, `clear`, `storm`. | config.json only |
| `lock.materialShapeChars` | bool | `true` | Varying shapes for password characters. | Infinity Suite > Lockscreen > Appearance > Use varying shapes for password characters |

### Media (`media`)

Media player handling.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `media.filterDuplicatePlayers` | bool | `true` | Hides duplicate entries of the same player in the media controls. | config.json only |

### Networking (`networking`)

Network requests made by the shell.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `networking.userAgent` | string | see source | User agent sent to web services that require one. | Infinity Suite > Misc > Services > Networking > User agent (for services that require it) |

### Notifications (`notifications`)

Notification pop-ups.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `notifications.timeout` | int | `7000` | Milliseconds a pop-up stays, unless the app sets its own. | Notifications > Pop-ups > Show for (ms) unless the app sets its own |
| `notifications.monitor.enable` | bool | `false` | Shows pop-ups on one monitor only. | Notifications > Pop-ups > Show on one monitor only |
| `notifications.monitor.name` | string | `""` | Monitor that shows the pop-ups, such as `eDP-1`. | Notifications > Pop-ups > Monitor name to show notifications on (e.g., eDP-1) |

### On-screen display (`osd`)

Volume, brightness and similar indicators.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `osd.timeout` | int | `1000` | Milliseconds an on-screen indicator stays. | Infinity Suite > Buttons > On-screen display > Timeout (ms) |

### On-screen keyboard (`osk`)

The on-screen keyboard.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `osk.layout` | string | `"qwerty_full"` | On-screen keyboard layout id (see `layouts.js` in the on-screen keyboard module). | config.json only |
| `osk.pinnedOnStartup` | bool | `false` | Keeps the on-screen keyboard docked when the shell starts. | System > Keyboard > On-screen keyboard > Pin on startup |

### Overlay (`overlay`)

The overlay with floating widgets.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `overlay.openingZoomAnimation` | bool | `true` | Zoom animation when the overlay opens. | Infinity Suite > Tools > Overlay: General > Enable opening zoom animation |
| `overlay.darkenScreen` | bool | `true` | Darkens the screen behind the overlay. | Infinity Suite > Tools > Overlay: General > Darken screen |
| `overlay.clickthroughOpacity` | real | `0.8` | Opacity of click-through widgets while the overlay is closed. | config.json only |
| `overlay.floatingImage.imageSource` | string | `"https://media.tenor.com/H5U5bJzj3oAAAAAi/kukuru.gif"` | URL or file of the floating image widget. | Infinity Suite > Tools > Overlay: Floating Image > Image source |
| `overlay.floatingImage.scale` | real | `0.5` | Scale of the floating image. | config.json only |

### Overview (`overview`)

The workspace overview.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `overview.enable` | bool | `true` | Enables the workspace overview. | Infinity Suite > Navigation > Overview > Enable |
| `overview.scale` | real | `0.18` | Window preview scale (0.18 = 18 %). | Navigation > Overview > Scale (%) |
| `overview.rows` | real | `2` | Rows of workspaces. | Infinity Suite > Navigation > Overview > Rows |
| `overview.columns` | real | `5` | Columns of workspaces. | Infinity Suite > Navigation > Overview > Columns |
| `overview.orderRightLeft` | bool | `false` | Orders workspaces right to left. | Navigation > Overview > Horizontal order |
| `overview.orderBottomUp` | bool | `false` | Orders workspaces bottom to top. | Navigation > Overview > Vertical order |
| `overview.centerIcons` | bool | `true` | Centres app icons on the window previews. | Infinity Suite > Navigation > Overview > Center icons |

### Region selector (`regionSelector`)

Screenshots, screen recording selection and image search.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `regionSelector.targetRegions.windows` | bool | `true` | Hints window regions. | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Windows |
| `regionSelector.targetRegions.layers` | bool | `false` | Hints layer-shell regions. | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Layers |
| `regionSelector.targetRegions.content` | bool | `true` | Hints image-like regions found locally by image processing (no AI). | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Content |
| `regionSelector.targetRegions.showLabel` | bool | `false` | Labels the hinted regions. | config.json only |
| `regionSelector.targetRegions.opacity` | real | `0.3` | Opacity of region hints. | config.json only |
| `regionSelector.targetRegions.contentRegionOpacity` | real | `0.8` | Opacity of content region hints. | config.json only |
| `regionSelector.targetRegions.selectionPadding` | int | `5` | Padding in pixels added around a chosen region. | config.json only |
| `regionSelector.rect.showAimLines` | bool | `true` | Aim lines in rectangular selection. | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Show aim lines |
| `regionSelector.circle.strokeWidth` | int | `6` | Stroke width of Circle to Search. | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Stroke width |
| `regionSelector.circle.padding` | int | `10` | Padding around a Circle to Search selection. | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Padding |
| `regionSelector.annotation.useSatty` | bool | `false` | Annotates with `satty` instead of `swappy`. | config.json only |

### Resources (`resources`)

CPU and memory polling.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `resources.updateInterval` | int | `3000` | Milliseconds between CPU and memory samples. | Infinity Suite > Misc > Services > Resources > Polling interval (ms) |
| `resources.historyLength` | int | `60` | Number of samples kept for graphs. | config.json only |

### System tray (`tray`)

The tray in the bar.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `tray.monochromeIcons` | bool | `true` | Tints tray icons. | Infinity Suite > Statusbar > Tray > Tint icons |
| `tray.showItemId` | bool | `false` | Shows the item ID in tray tooltips (for filling `pinnedItems`). | config.json only |
| `tray.invertPinnedItems` | bool | `true` | Makes `pinnedItems` a whitelist for the tray and a blacklist for the pinned area. | Infinity Suite > Statusbar > Tray > Make icons pinned by default |
| `tray.pinnedItems` | list<var> | `[ "Fcitx" ]` | Tray item IDs. | config.json only |
| `tray.filterPassive` | bool | `true` | Hides tray items whose status is passive. | config.json only |

### Music recognition (`musicRecognition`)

The song recognition tool.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `musicRecognition.timeout` | int | `16` | Total seconds before song recognition gives up. | Infinity Suite > Misc > Services > Music Recognition > Total duration timeout (s) |
| `musicRecognition.interval` | int | `4` | Seconds between recognition attempts. | Infinity Suite > Misc > Services > Music Recognition > Polling interval (s) |

### Search (`search`)

The search bar of the overview.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `search.nonAppResultDelay` | int | `30` | Milliseconds before non-app results appear (avoids lag while typing). | config.json only |
| `search.engineBaseUrl` | string | `"https://www.google.com/search?q="` | Search URL prefix for web search. | Infinity Suite > Misc > Services > Search > Base URL |
| `search.excludedSites` | list<string> | `["quora.com", "facebook.com"]` | Sites left out of search results. | config.json only |
| `search.sloppy` | bool | `false` | Levenshtein-distance matching instead of fuzzy matching. | Infinity Suite > Misc > Services > Search > Use Levenshtein distance-based algorithm instead of fuzzy |
| `search.prefix.showDefaultActionsWithoutPrefix` | bool | `true` | Shows default actions even without a prefix. | config.json only |
| `search.prefix.action` | string | `"/"` | Prefix for actions. | Infinity Suite > Misc > Services > Search > Action |
| `search.prefix.app` | string | `">"` | Prefix for apps. | config.json only |
| `search.prefix.clipboard` | string | `";"` | Prefix for clipboard history. | Infinity Suite > Misc > Services > Search > Clipboard |
| `search.prefix.emojis` | string | `":"` | Prefix for emojis. | Infinity Suite > Misc > Services > Search > Emojis |
| `search.prefix.math` | string | `"="` | Prefix for calculations. | Infinity Suite > Misc > Services > Search > Math |
| `search.prefix.shellCommand` | string | `"$"` | Prefix for shell commands. | Infinity Suite > Misc > Services > Search > Shell command |
| `search.prefix.webSearch` | string | `"?"` | Prefix for web search. | Infinity Suite > Misc > Services > Search > Web search |
| `search.imageSearch.imageSearchEngineBaseUrl` | string | `"https://lens.google.com/uploadbyurl?url="` | URL prefix used to search a picture by image. | config.json only |
| `search.imageSearch.useCircleSelection` | bool | `false` | Circle to Search instead of rectangular selection. | Infinity Suite > Tools > Region selector (screen snipping/Google Lens) > Google Lens |

### Sidebars (`sidebar`)

The left sidebar, the right sidebar and the quick settings panel.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `sidebar.keepRightSidebarLoaded` | bool | `true` | Keeps the right sidebar loaded: faster to open, about 15 MB more memory. | Infinity Suite > QS Panel > Sidebars > Keep right sidebar loaded |
| `sidebar.translator.enable` | bool | `false` | Enables the translator tab of the left sidebar. | Infinity Suite > QS Panel > Sidebars > Enable translator |
| `sidebar.translator.delay` | int | `300` | Milliseconds before a translation request is sent. | config.json only |
| `sidebar.ai.textFadeIn` | bool | `false` | Fades in AI reply text. | config.json only |
| `sidebar.booru.allowNsfw` | bool | `false` | Allows NSFW results in the anime tab. | config.json only |
| `sidebar.booru.defaultProvider` | string | `"yandere"` | Default image board of the anime tab. | config.json only |
| `sidebar.booru.limit` | int | `20` | Results per request. | config.json only |
| `sidebar.booru.zerochan.username` | string | `"[unset]"` | Zerochan user name. | config.json only |
| `sidebar.cornerOpen.enable` | bool | `true` | Opens sidebars by clicking or hovering the screen corners. | QS Panel > Sidebars > Corner open > Enable |
| `sidebar.cornerOpen.bottom` | bool | `false` | Corners at the bottom of the screen. | Infinity Suite > QS Panel > Sidebars > Place at bottom |
| `sidebar.cornerOpen.valueScroll` | bool | `true` | Scrolling over the corner regions changes brightness and volume. | Infinity Suite > QS Panel > Sidebars > Value scroll |
| `sidebar.cornerOpen.clickless` | bool | `false` | Opens by hovering instead of clicking. | Infinity Suite > QS Panel > Sidebars > Hover to trigger |
| `sidebar.cornerOpen.cornerRegionWidth` | int | `250` | Width of the corner region in pixels. | Infinity Suite > QS Panel > Sidebars > Region width |
| `sidebar.cornerOpen.cornerRegionHeight` | int | `5` | Height of the corner region in pixels. | Infinity Suite > QS Panel > Sidebars > Region height |
| `sidebar.cornerOpen.visualize` | bool | `false` | Draws the corner regions. | Infinity Suite > QS Panel > Sidebars > Visualize region |
| `sidebar.cornerOpen.clicklessCornerEnd` | bool | `true` | Hovering the very end of the corner opens the sidebar even when hover mode is off. | Infinity Suite > QS Panel > Sidebars > Force hover open at absolute corner |
| `sidebar.cornerOpen.clicklessCornerVerticalOffset` | int | `1` | Vertical offset of the hover trigger; with a non-zero value only the vertical edge triggers. | Infinity Suite > QS Panel > Sidebars > with vertical offset |
| `sidebar.quickToggles.style` | string | `"android"` | `classic` or `android`. | Infinity Suite > QS Panel > Sidebars > Quick toggles |
| `sidebar.quickToggles.android.columns` | int | `5` | Unused by the Android 17 layout. | config.json only |
| `sidebar.quickToggles.android.maxRowsPerPage` | int | `4` | Rows of tiles per page. | Infinity Suite > QS Panel > Quick settings panel > Rows per page |
| `sidebar.quickToggles.android.tileColumns` | int | `4` | Grid columns (3 to 5). | Infinity Suite > QS Panel > Quick settings panel > Columns |
| `sidebar.quickToggles.android.tileShape` | string | `"pill"` | `pill`, `rounded` or `square`. | Infinity Suite > QS Panel > Quick settings panel > Tile shape |
| `sidebar.quickToggles.android.brightnessSideAction` | string | `"nightLight"` | Button next to the brightness slider: `nightLight`, `antiFlashbang` or `none`. | config.json only |
| `sidebar.quickToggles.android.toggles` | list<var> | see source | Tiles, in order: list of `{ "type": ..., "size": 1 or 2 }`. Types: `network`, `bluetooth`, `audio`, `nightLight`, `idleInhibitor`, `mic`, `darkMode`, `notifications`, `antiFlashbang`, `cloudflareWarp`, `colorPicker`, `easyEffects`, `gameMode`, `musicRecognition`, `onScreenKeyboard`, `powerProfile`, `screenSnip`. Edited in the panel's edit mode. | config.json only |
| `sidebar.quickPanel.background.enable` | bool | `false` | Shows a picture behind the clock and date of the quick settings panel. | Infinity Suite > QS Panel > Quick settings panel > Header image |
| `sidebar.quickPanel.background.imagePath` | string | `""` | Picture file. Empty = use the current wallpaper. | Infinity Suite > QS Panel > Quick settings panel > Image file |
| `sidebar.quickPanel.background.headerHeight` | int | `200` | Header height in pixels. | Infinity Suite > QS Panel > Quick settings panel > Header height (px) |
| `sidebar.quickPanel.background.dim` | int | `45` | Darkening over the picture in percent. | Infinity Suite > QS Panel > Quick settings panel > Image darkening (%) |
| `sidebar.quickPanel.background.fullPanel` | bool | `false` | `false` header only, `true` the whole panel. | Infinity Suite > QS Panel > Quick settings panel > Image covers |
| `sidebar.quickSliders.enable` | bool | `false` | Shows sliders in the quick settings panel. | QS Panel > Sidebars > Sliders > Enable |
| `sidebar.quickSliders.showMic` | bool | `false` | Microphone slider. | QS Panel > Sidebars > Sliders > Microphone |
| `sidebar.quickSliders.showVolume` | bool | `true` | Volume slider. | QS Panel > Sidebars > Sliders > Volume |
| `sidebar.quickSliders.showBrightness` | bool | `true` | Brightness slider. | QS Panel > Sidebars > Sliders > Brightness |

### Screen recording (`screenRecord`)

Where recordings are saved.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `screenRecord.savePath` | string | `Directories.videos.replace("file://","")` | Folder for recordings. Default: your Videos folder. | Infinity Suite > Misc > Services > Save paths > Video Recording Path |

### Screenshots (`screenSnip`)

Where screenshots are saved.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `screenSnip.savePath` | string | `""` | Folder for screenshots. Empty = only copy to the clipboard. | Infinity Suite > Misc > Services > Save paths > Screenshot Path (leave empty to just copy) |

### Sounds (`sounds`)

Sound effects.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `sounds.battery` | bool | `false` | Plays a sound when the battery is low or full. | Infinity Suite > Misc > General > Sounds > Battery |
| `sounds.pomodoro` | bool | `false` | Plays a sound when a timer or Pomodoro phase ends. | Infinity Suite > Misc > General > Sounds > Pomodoro |
| `sounds.theme` | string | `"freedesktop"` | Freedesktop sound theme used for alerts. | config.json only |

### Theme store (`themeStore`)

The community theme catalog.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `themeStore.catalogUrl` | string | `""` | Catalog address. Empty = the community catalog. A `file://` URL works. | config.json only |

### Time (`time`)

Clock and date formats and the Pomodoro timer.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `time.format` | string | `"hh:mm"` | Clock format: `hh:mm` (24 hour), `h:mm ap` (12 hour, am/pm) or `h:mm AP` (12 hour, AM/PM). | System > Date & time > 12-hour / 24-hour format |
| `time.shortDateFormat` | string | `"dd/MM"` | Short date format. | config.json only |
| `time.dateWithYearFormat` | string | `"dd/MM/yyyy"` | Date format with the year. | config.json only |
| `time.dateFormat` | string | `"ddd, dd/MM"` | Date format with the weekday. | config.json only |
| `time.pomodoro.breakTime` | int | `300` | Break length in seconds. | config.json only |
| `time.pomodoro.cyclesBeforeLongBreak` | int | `4` | Focus cycles before a long break. | config.json only |
| `time.pomodoro.focus` | int | `1500` | Focus length in seconds. | config.json only |
| `time.pomodoro.longBreak` | int | `900` | Long break length in seconds. | config.json only |
| `time.secondPrecision` | bool | `false` | Clocks show seconds accurately. | System > Date & time > Clock > Second precision |

### Updates (`updates`)

Background update checks.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `updates.enableCheck` | bool | `true` | Checks for updates in the background. | System > Software updates > Notifications > Check for updates in the background |
| `updates.checkInterval` | int | `120` | Minutes between checks. | System > Software updates > Notifications > Check every (minutes) |
| `updates.adviseUpdateThreshold` | int | `75` | Number of pending packages above which an update is advised. | config.json only |
| `updates.stronglyAdviseUpdateThreshold` | int | `200` | Number of pending packages above which an update is strongly advised. | config.json only |

### Wallpaper selector (`wallpaperSelector`)

The wallpaper selector panel.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `wallpaperSelector.useSystemFileDialog` | bool | `false` | Uses the system file picker instead of the built-in selector. | Infinity Suite > Tools > Wallpaper selector > Use system file picker |

### Windows (`windows`)

Title bar of the shell's own windows.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `windows.showTitlebar` | bool | `true` | Title bar and window buttons on the shell's own windows (Settings, Phone Hub). | config.json only |
| `windows.centerTitle` | bool | `true` | Centres the title. | config.json only |

### Hacks (`hacks`)

Timing workarounds.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `hacks.arbitraryRaceConditionDelay` | int | `20` | Milliseconds of delay used by the overview and the clipboard history to avoid timing problems. | config.json only |

### Showcase mode (`showcase`)

Generic names instead of personal ones, for screenshots and screen recordings.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `showcase.enable` | bool | `false` | Wi-Fi networks, saved networks and the hotspot are shown under made-up names (actions keep using the real ones), and volumes by their size instead of their labels. The File Manager follows the same switch: it restarts with a demo home folder and generic drive names. | Security & privacy > Privacy > Showcase mode |

### Work safety (`workSafety`)

Hides some content on public networks.

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `workSafety.enable.wallpaper` | bool | `false` | Hides the wallpaper when its path contains a file keyword and the current network name contains a network keyword. | Infinity Suite > Misc > General > Work safety > Hide sussy/anime wallpapers |
| `workSafety.enable.clipboard` | bool | `false` | Hides clipboard images in the overview search when the network name matches a network keyword and the entry matches a link keyword. | Infinity Suite > Misc > General > Work safety > Hide clipboard images copied from sussy sources |
| `workSafety.triggerCondition.networkNameKeywords` | list<string> | see source | Network name keywords that activate work safety. | config.json only |
| `workSafety.triggerCondition.fileKeywords` | list<string> | see source | File path keywords treated as sensitive. | config.json only |
| `workSafety.triggerCondition.linkKeywords` | list<string> | see source | Link keywords treated as sensitive. | config.json only |

### Waffles (`waffles`)

Options of the Windows-style panel family (`panelFamily` = `waffle`).

| Key | Type | Default | Description | Settings |
|---|---|---|---|---|
| `waffles.tweaks.switchHandlePositionFix` | bool | `true` | Windows-style panel family: switch handle position fix. | config.json only |
| `waffles.tweaks.smootherMenuAnimations` | bool | `true` | Windows-style panel family: smoother menu animations. | config.json only |
| `waffles.tweaks.smootherSearchBar` | bool | `true` | Windows-style panel family: smoother search bar. | config.json only |
| `waffles.bar.bottom` | bool | `true` | Windows-style bar at the bottom. | config.json only |
| `waffles.bar.leftAlignApps` | bool | `false` | Windows-style bar: apps aligned left. | config.json only |
| `waffles.actionCenter.toggles` | list<string> | see source | Windows-style action centre toggle IDs, in order. | config.json only |
| `waffles.calendar.force2CharDayOfWeek` | bool | `true` | Two-character weekday names in the calendar. | config.json only |
