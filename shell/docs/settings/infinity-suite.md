# Infinity Suite

The **Infinity Suite** is the first row of the Settings home list. It is the customisation hub: one screen of tiles that lead to the pages that change how the desktop looks and behaves. It is modelled on the Infinity Suite page of the Project Infinity X ROM.

![The Infinity Suite hub](../images/settings-home.png)

Each page below says where it is, what it changes, the `config.json` key of every row, and what it needs. Keys are relative to [`config.json`](../configuration.md). A row marked "none" does not write to the config file.

## Contents

- [The hub](#the-hub)
- [Statusbar](#statusbar)
- [QS Panel](#qs-panel)
- [Lock screen](#lock-screen)
- [Clock styles](#clock-styles)
- [Desktop clock & widgets (Background)](#desktop-clock--widgets-background)
- [Themes](#themes)
- [Settings style](#settings-style)
- [Font style](#font-style)
- [Buttons](#buttons)
- [Tools (Overlays and tools)](#tools-overlays-and-tools)
- [Navigation](#navigation)
- [Notification](#notification)
- [Misc](#misc)
- [Edge light](#edge-light)
- [Services](#services)
- [General](#general)
- [Advanced](#advanced)
- [Team](#team)
- [Interface (index page)](#interface-index-page)

## The hub

| Tile | Opens |
|---|---|
| Colors | [Wallpaper & style > Colors](wallpaper-and-style.md#colors). Shows the first colours of the current palette. |
| Wallpapers | [Wallpaper & style > Wallpapers](wallpaper-and-style.md#wallpapers). |
| Themes (two buttons) | The first button switches between dark and light theme. The second, "Aa", opens [Font style](#font-style). The tile itself opens [Themes](#themes). |
| Lockscreen | [Lock screen](#lock-screen). Shows a live preview of the lock screen clock. |
| Statusbar | [Statusbar](#statusbar). |
| QS Panel | [QS Panel](#qs-panel). |
| Desktop clock & widgets | [Desktop clock & widgets](#desktop-clock--widgets-background). Shows a small preview of the desktop clock. |
| Buttons, Tools, Notification | [Buttons](#buttons), [Tools](#tools-overlays-and-tools), [Notifications](notifications.md). |
| Navigation, Misc, Team | [Navigation](#navigation), [Misc](#misc), [Team](#team). |

Long press (or right click) on the wallpaper banner of the home list blurs it. This is the same switch as [Settings style](#settings-style).

## Statusbar

**Infinity Suite > Statusbar.** The bar at the edge of the screen. See also [bar indicators](../features/bar-indicators.md) for the traffic monitor and the battery bar. Rows are disabled (greyed) while their parent switch is off.

![The Statusbar page](../images/settings-bar.png)


**Notifications**

| Row | What it does | Default | Key |
|---|---|---|---|
| Unread indicator: show count | Shows the number of unread notifications next to the bell. | `false` | `bar.indicators.notifications.showUnreadCount` |


**Positioning**

| Row | What it does | Default | Key |
|---|---|---|---|
| Bar position | Top, Left, Bottom or Right. Top and Bottom set `bar.bottom`; Left and Right set `bar.vertical` (see below). | `false` | `bar.bottom` |
| Bar position (vertical) | Vertical bar. With `bottom` = false it sits at the left edge, with `bottom` = true at the right edge. | `false` | `bar.vertical` |
| Automatically hide | Hides the bar until you move the pointer to its screen edge. | `false` | `bar.autoHide.enable` |
| Corner style | 0 Hug (follows the screen corners), 1 Float, 2 Plain rectangle. | `0` | `bar.cornerStyle` |
| Group style | Pills (grouped items) or Line-separated. Line-separated sets `borderless` to `true`. | `false` | `bar.borderless` |


**Tray**

| Row | What it does | Default | Key |
|---|---|---|---|
| Make icons pinned by default | Makes `pinnedItems` a whitelist for the tray and a blacklist for the pinned area. | `true` | `tray.invertPinnedItems` |
| Tint icons | Tints tray icons. | `true` | `tray.monochromeIcons` |


**Utility buttons**

| Row | What it does | Default | Key |
|---|---|---|---|
| Screen snip | Screen snip button. | `true` | `bar.utilButtons.showScreenSnip` |
| Color picker | Colour picker button. | `false` | `bar.utilButtons.showColorPicker` |
| Keyboard toggle | On-screen keyboard button. | `true` | `bar.utilButtons.showKeyboardToggle` |
| Mic toggle | Microphone mute button. | `false` | `bar.utilButtons.showMicToggle` |
| Dark/Light toggle | Dark/light mode button. | `true` | `bar.utilButtons.showDarkModeToggle` |
| Performance Profile toggle | Performance profile button. | `false` | `bar.utilButtons.showPerformanceProfileToggle` |
| Record | Screen record button. | `false` | `bar.utilButtons.showScreenRecord` |


**Weather**

| Row | What it does | Default | Key |
|---|---|---|---|
| Enable | Shows the weather in the bar. Location, units and refresh interval are on [Services](#services). Weather data comes from `wttr.in` through `curl`; without network or `curl` the widget stays empty. | `false` | `bar.weather.enable` |


**Workspaces**

| Row | What it does | Default | Key |
|---|---|---|---|
| Always show numbers | Always shows workspace numbers. | `false` | `bar.workspaces.alwaysShowNumbers` |
| Show app icons | Shows app icons on the workspace indicator. | `true` | `bar.workspaces.showAppIcons` |
| Tint app icons | Tints the app icons on workspaces. | `true` | `bar.workspaces.monochromeIcons` |
| Workspaces shown | Number of workspaces shown. | `10` | `bar.workspaces.shown` |
| Number show delay when pressing Super (ms) | Delay in milliseconds before numbers appear while you hold Super. | `300` | `bar.workspaces.showNumberDelay` |
| Number style | Normal, Han chars or Roman. | `["1", "2"]` | `bar.workspaces.numberMap` |


**Tooltips**

| Row | What it does | Default | Key |
|---|---|---|---|
| Click to show | Bar tooltips open on click instead of on hover. | `false` | `bar.tooltips.clickToShow` |


**Network traffic monitor**

| Row | What it does | Default | Key |
|---|---|---|---|
| Show in the bar | Shows live upload and download speed in the bar. See [bar indicators](../features/bar-indicators.md). | `false` | `bar.networkTraffic.enable` |
| Display mode | Upload only, Download only, or Upload and download. | `3` | `bar.networkTraffic.mode` |
| Traffic measurement units | Kilobits per second (kb/s), Megabits per second (Mb/s), Kilobytes per second (kB/s), Megabytes per second (MB/s), or Automatic (kB/s or MB/s). | `4` | `bar.networkTraffic.units` |
| Layout | Stacked puts upload and download on two lines when both are shown. Single line puts them side by side. | `"stacked"` | `bar.networkTraffic.layout` |
| Auto hide | Hides the monitor while the network is idle. | `false` | `bar.networkTraffic.autoHide` |
| Auto hide threshold (kB/s) | Speed in kB/s below which the monitor counts as idle. | `0` | `bar.networkTraffic.autoHideThreshold` |
| Hide arrows | Hides the up and down arrows. | `false` | `bar.networkTraffic.hideArrows` |
| Refresh interval (s) | Seconds between samples. | `2` | `bar.networkTraffic.refreshInterval` |


**Battery bar**

| Row | What it does | Default | Key |
|---|---|---|---|
| Enable | Thin battery-level line on the edge of the bar. See [bar indicators](../features/bar-indicators.md). | `false` | `bar.batteryBar.enable` |
| Thickness (px) | Thickness in pixels. | `2` | `bar.batteryBar.thickness` |
| Alignment | Regular, Center-mirrored or Reversed. | `0` | `bar.batteryBar.style` |
| Blend colors | Blends from the empty colour to the full colour with the charge level. | `true` | `bar.batteryBar.blendColors` |
| Reverse color direction | Blends the other way around the colour wheel. | `false` | `bar.batteryBar.blendReverse` |
| Color | Primary, Secondary or Tertiary. | `"primary"` | `bar.batteryBar.color` |
| Low battery color | Error, Tertiary or Secondary. | `"error"` | `bar.batteryBar.lowColor` |
| Charging animation | Animates the line while charging. | `true` | `bar.batteryBar.animate` |
| Custom charging color | Uses `chargingColor` while charging. | `true` | `bar.batteryBar.customChargingColor` |
| Charging color | Primary, Secondary or Tertiary. | `"tertiary"` | `bar.batteryBar.chargingColor` |


Not on this page (only in `config.json`): `bar.showActiveWindow`, `bar.showBackground`, `bar.verbose`, `bar.topLeftIcon`, `bar.floatStyleShadow`, `bar.screenList`, `bar.resources.*`, `bar.autoHide.hoverRegionWidth`, `bar.autoHide.pushWindows`, `bar.autoHide.showWhenPressingSuper.*`, `bar.workspaces.useNerdFont`, `tray.pinnedItems`, `tray.filterPassive`, `tray.showItemId`. See the [reference](../configuration.md#bar-bar).

**Requirements:** none, except `curl` for the weather and, for the Performance Profile toggle, `power-profiles-daemon`. No row asks for administrator rights.

## QS Panel

**Infinity Suite > QS Panel.** The two sidebars and the Android-style quick settings panel. See [quick settings](../features/quick-settings.md) for how the panel works.

![The QS Panel page](../images/settings-qs-panel.png)

**Sidebars**


| Row | What it does | Default | Key |
|---|---|---|---|
| Keep right sidebar loaded | Keeps the right sidebar loaded: faster to open, about 15 MB more memory. | `true` | `sidebar.keepRightSidebarLoaded` |
| Enable translator | Enables the translator tab of the left sidebar. | `false` | `sidebar.translator.enable` |
| Quick toggles | Classic or Android. | `"android"` | `sidebar.quickToggles.style` |
| Sliders > Enable | Shows sliders in the quick settings panel. | `false` | `sidebar.quickSliders.enable` |
| Sliders > Brightness | Brightness slider. | `true` | `sidebar.quickSliders.showBrightness` |
| Sliders > Volume | Volume slider. | `true` | `sidebar.quickSliders.showVolume` |
| Sliders > Microphone | Microphone slider. | `false` | `sidebar.quickSliders.showMic` |
| Corner open > Enable | Opens sidebars by clicking or hovering the screen corners. | `true` | `sidebar.cornerOpen.enable` |
| Corner open > Hover to trigger | Opens by hovering the corner instead of clicking. | `false` | `sidebar.cornerOpen.clickless` |
| Corner open > Force hover open at absolute corner | Hovering the very end of the corner opens the sidebar even when hover mode is off. | `true` | `sidebar.cornerOpen.clicklessCornerEnd` |
| Corner open > with vertical offset | Vertical offset of the hover trigger; with a non-zero value only the vertical edge triggers. | `1` | `sidebar.cornerOpen.clicklessCornerVerticalOffset` |
| Corner open > Place at bottom | Corners at the bottom of the screen. | `false` | `sidebar.cornerOpen.bottom` |
| Corner open > Value scroll | Scrolling over the corners changes brightness and volume. | `true` | `sidebar.cornerOpen.valueScroll` |
| Corner open > Visualize region | Draws the corner regions. | `false` | `sidebar.cornerOpen.visualize` |
| Corner open > Region width | Width of the corner region in pixels. | `250` | `sidebar.cornerOpen.cornerRegionWidth` |
| Corner open > Region height | Height of the corner region in pixels. | `5` | `sidebar.cornerOpen.cornerRegionHeight` |


**Quick settings panel**

| Row | What it does | Default | Key |
|---|---|---|---|
| Header image | Shows a picture behind the clock and date of the quick settings panel. | `false` | `sidebar.quickPanel.background.enable` |
| Image file | Picture file, or **Use current wallpaper** (empty value). | `""` | `sidebar.quickPanel.background.imagePath` |
| Image covers | Header only (`false`) or Whole panel (`true`). | `false` | `sidebar.quickPanel.background.fullPanel` |
| Header height (px) | Header height in pixels. | `200` | `sidebar.quickPanel.background.headerHeight` |
| Image darkening (%) | Darkening over the picture in percent. | `45` | `sidebar.quickPanel.background.dim` |
| Tile shape | Pill, Rounded rectangle or Rounded square. | `"pill"` | `sidebar.quickToggles.android.tileShape` |
| Columns | Grid columns (3 to 5). | `4` | `sidebar.quickToggles.android.tileColumns` |
| Rows per page | Rows of tiles per page. | `4` | `sidebar.quickToggles.android.maxRowsPerPage` |


The tiles themselves (which ones, their order and size) are edited in the panel, in its edit mode, and stored in `sidebar.quickToggles.android.toggles`. Other options that only exist in `config.json`: `sidebar.quickToggles.android.brightnessSideAction`, `sidebar.ai.textFadeIn`, `sidebar.booru.*`, `sidebar.translator.delay`.

**Requirements:** the translator needs `translate-shell` (`trans`). The AI and anime tabs follow [`policies.ai` and `policies.weeb`](../configuration.md#policies-policies). No row asks for administrator rights.

## Lock screen

**Infinity Suite > Lockscreen** (also reached from Display > Lock screen and from Wallpaper & style). It has a live preview at the top (with a "Blurred wallpaper" chip when blur is on). See [lock screen](../features/lock-screen.md) for the features.

![Lock screen widgets, weather effects and depth effect](../images/settings-lock-effects.png)

**Clock**


| Row | What it does | Default | Key |
|---|---|---|---|
| Clock style | Opens [Clock styles](#clock-styles) to choose the style. | `"android"` | `background.widgets.clock.styleLocked` |
| Android clock: layout | Stacked or Inline. | `"stacked"` | `lock.clock.layout` |
| Clock position | Top or Center. | `"top"` | `lock.clock.position` |
| Clock color | Primary, Secondary, Tertiary or Neutral. | `"primary"` | `lock.clock.color` |
| Two-tone clock (minutes in the tertiary accent) | Minutes in the tertiary accent. | `true` | `lock.clock.twoTone` |
| Show date above the clock | Shows the date above the clock. | `true` | `lock.clock.showDate` |
| Clock size | Clock scale factor. | `1.0` | `lock.clock.size` |
| Clock weight | Variable font weight (100 to 1000). | `650` | `lock.clock.weight` |


**Widgets** (under the clock)

| Row | What it does | Default | Key |
|---|---|---|---|
| Weather | Weather icon and temperature under the clock. | `false` | `lock.widgets.weather` |
| Battery | Battery level under the clock (laptops only). | `false` | `lock.widgets.battery` |
| Now playing | Title and artist of the active player. | `false` | `lock.widgets.media` |
| Next task or date | The first open task of your to-do list, or the long date when there is none. | `false` | `lock.widgets.agenda` |


**Weather effects**

| Row | What it does | Default | Key |
|---|---|---|---|
| Weather effects over the wallpaper | A light animated layer (rain, snow, fog, clear sky glow, storm) behind the clock. It follows the current weather and pauses on a low battery. | `false` | `lock.weatherFx.enable` |
| Effect | Automatic (follow the weather), Rain, Snow, Fog and clouds, Clear sky or Storm. | `"auto"` | `lock.weatherFx.effect` |
| Intensity | Strength from 0 to 1 (never below 5 %). | `0.5` | `lock.weatherFx.intensity` |


**Depth effect**

| Row | What it does | Default | Key |
|---|---|---|---|
| Depth effect (subject in front of the clock) | The wallpaper's subject is cut out and drawn over the clock. The mask is generated automatically with `rembg` when the wallpaper changes. Lock screen blur is turned off while this is active. The page tells you if the mask is missing, if the effect is paused for this wallpaper (the subject would hide too much of the clock) or active. | `false` | `lock.depth.enable` |
| Depth mask model | Fast (`u2netp`, 5 MB) or Accurate (ISNet, about 170 MB download). | `"u2netp"` | `lock.depth.model` |


**Appearance**

| Row | What it does | Default | Key |
|---|---|---|---|
| Center clock | Centres the clock on the lock screen. | `true` | `lock.centerClock` |
| Show "Locked" text | Shows the "Locked" label. | `true` | `lock.showLockedText` |
| Use varying shapes for password characters | Varying shapes for password characters. | `true` | `lock.materialShapeChars` |
| Enable blur | Blurs the wallpaper on the lock screen. | `true` | `lock.blur.enable` |
| Extra wallpaper zoom (%) | Extra wallpaper zoom behind the blur (1.1 = 10 %). | `1.1` | `lock.blur.extraZoom` |


**Behavior and security**

| Row | What it does | Default | Key |
|---|---|---|---|
| Use Hyprlock (instead of Quickshell) | Uses Hyprlock instead of the built-in lock screen. Fingerprint unlock then follows Hyprlock's own configuration. | `false` | `lock.useHyprlock` |
| Launch on startup | Locks the session when the shell starts. Useful when you have no display manager that logs you in with a password. | `false` | `lock.launchOnStartup` |
| Require password to power off/restart | Only makes accidents a little harder: on most devices you can hold the power button. | `false` | `lock.security.requirePasswordToPower` |
| Also unlock keyring | Unlocks the keyring with the password you type. Your browser and the AI sidebar usually need it. | `true` | `lock.security.unlockKeyring` |


`lock.blur.radius` and `lock.security.fingerprint` (also on the [Fingerprint](security.md#fingerprint) page) are not on this page.

**Requirements and failure modes**

| Feature | Needs | If missing |
|---|---|---|
| Depth effect | `rembg` in the shell's Python environment (`~/.local/state/quickshell/.venv`) | The page says "Mask: not generated yet for this wallpaper (needs rembg in the shell's Python environment)". The effect stays off. The ISNet model is downloaded on first use. |
| Weather widget and weather effects | `curl` and network access (`wttr.in`) | The weather widget stays empty and the effect cannot follow the weather. |
| Hyprlock (`lock.useHyprlock`) | `hyprlock` installed and configured | Keep the option off to use the built-in lock screen. |
| Fingerprint | `fprintd` | Password only. |

No row asks for administrator rights.

## Clock styles

**Infinity Suite > Lockscreen > Clock style** and **Infinity Suite > Themes > Desktop clock style** (also from Wallpaper & style > Clock). Both pages are the same picker: a preview, **Previous style** and **Next style** buttons, and **Apply**. The applied style is marked "Applied".

| Page | Key | Default |
|---|---|---|
| Lock screen clock style | `background.widgets.clock.styleLocked` | `android` |
| Desktop clock style | `background.widgets.clock.style` | `cookie` |

Styles (id, name): `android` Android, `cookie` Cookie (analog clock on a cookie shape), `digital` Digital, `tallstack` Tall Stack, `thinleft` Thin Left, `overlap` Overlap Duo, `outline` Outline, `datefirst` Date Focus, `capsules` Capsules, `compact` Compact (desktop only), `seconds` With Seconds (desktop only).

## Desktop clock & widgets (Background)

**Infinity Suite > Desktop clock & widgets.** The page title is "Background". See [desktop clock](../features/desktop-clock.md).

![The Background page](../images/settings-background.png)

**Animated wallpaper** (details in [animated wallpapers](../animated-wallpapers.md))


| Row | What it does | Default | Key |
|---|---|---|---|
| Animate wallpaper packs | A wallpaper from an animated pack moves slowly. Any other picture stays still. | `false` | `background.animatedLayers.enable` |
| Add a pack from a .zip file | Installs a pack with `scripts/images/animated-wallpaper.py install`. Uses `kdialog` for the file chooser. | | none |
| Make a pack from a picture | Builds a pack from a flat, layered picture (3 to 7 solid tones). Needs `numpy` and `Pillow` in the shell's Python environment. | | none |
| How packs are made | Opens the pack format document. | | none |
| Speed (%) | Animation speed in percent; 100 = waves of about ten seconds. | `50` | `background.animatedLayers.speed` |
| Movement (%) | How far the layers move, in percent. | `100` | `background.animatedLayers.amount` |
| Frames per second | Frame rate of the animation. | `30` | `background.animatedLayers.fps` |
| Pause on battery | Keeps the wallpaper still while the laptop is unplugged. | `false` | `background.animatedLayers.pauseOnBattery` |


**Parallax**

| Row | What it does | Default | Key |
|---|---|---|---|
| Vertical | Parallax also moves the wallpaper vertically. | `false` | `background.parallax.vertical` |
| Depends on workspace | The wallpaper shifts with the active workspace. | `false` | `background.parallax.enableWorkspace` |
| Depends on sidebars | The wallpaper shifts when a sidebar opens. | `false` | `background.parallax.enableSidebar` |
| Preferred wallpaper zoom (%) | Wallpaper zoom relative to its size (1.07 = 7 % larger); `Preferred wallpaper zoom` in Settings shows it as a percentage. | `1.07` | `background.parallax.workspaceZoom` |


**Widget: Clock**

| Row | What it does | Default | Key |
|---|---|---|---|
| Enable | Shows the clock widget on the desktop. | `true` | `background.widgets.clock.enable` |
| Placement | Draggable, Least busy or Most busy. Dragging stores `x` and `y`. | `"leastBusy"` | `background.widgets.clock.placementStrategy` |
| Show only when locked | Shows the clock only on the lock screen. | `false` | `background.widgets.clock.showOnlyWhenLocked` |
| Clock style | Opens the [style picker](#clock-styles). | `"cookie"` | `background.widgets.clock.style` |
| Clock style (locked) | Opens the style picker for the lock screen. | `"android"` | `background.widgets.clock.styleLocked` |
| Clock color | Primary, Secondary, Tertiary or Neutral. For the extra styles. | `"primary"` | `background.widgets.clock.custom.color` |
| Two-tone clock (minutes in the tertiary accent) | Draws the minutes in the tertiary accent. | `true` | `background.widgets.clock.custom.twoTone` |
| Clock size | Scale factor of the extra clock styles on the desktop. | `1.0` | `background.widgets.clock.custom.size` |


*Digital clock settings* (font width and roundness only work with fonts that have those axes, such as Google Sans Flex):

| Row | What it does | Default | Key |
|---|---|---|---|
| Vertical | Stacks hours and minutes vertically. | `false` | `background.widgets.clock.digital.vertical` |
| Animate time change | Animates digit changes. | `true` | `background.widgets.clock.digital.animateChange` |
| Show date | Shows the date below the digital clock. | `true` | `background.widgets.clock.digital.showDate` |
| Use adaptive alignment | Aligns date and quote left, centre or right depending on the clock position. | `true` | `background.widgets.clock.digital.adaptiveAlignment` |
| Font family | Font family of the digital clock. | `"Google Sans Flex"` | `background.widgets.clock.digital.font.family` |
| Font weight | Font weight. | `350` | `background.widgets.clock.digital.font.weight` |
| Font size | Font size. | `90` | `background.widgets.clock.digital.font.size` |
| Font width | Font width axis (only for variable fonts such as Google Sans Flex). | `100` | `background.widgets.clock.digital.font.width` |
| Font roundness | Font roundness axis (only for fonts that have it). | `0` | `background.widgets.clock.digital.font.roundness` |


*Cookie clock settings:*

| Row | What it does | Default | Key |
|---|---|---|---|
| Auto styling with Gemini | Gemini categorises the wallpaper and the shell picks a preset. Needs a Gemini API key (set in the left sidebar). The image is downscaled before upload, but do not use wallpapers with sensitive content. | `false` | `background.widgets.clock.cookie.aiStyling` |
| Use old sine wave cookie implementation | Older sine-wave cookie shape: softer, less dramatic morphing. | `false` | `background.widgets.clock.cookie.useSineCookie` |
| Sides | Number of sides of the cookie shape. | `14` | `background.widgets.clock.cookie.sides` |
| Constantly rotate | Always rotates. Very expensive (about 50 % of an Intel UHD GPU), so rarely worth it. | `false` | `background.widgets.clock.cookie.constantlyRotate` |
| Hour marks | Hour marks. Only with the `dots` or `full` dial. | `false` | `background.widgets.clock.cookie.hourMarks` |
| Digits in the middle | Digits in the middle of the dial. Not with the `numbers` dial. | `true` | `background.widgets.clock.cookie.timeIndicators` |
| Dial style | Dots, Full or Numbers. | `"full"` | `background.widgets.clock.cookie.dialNumberStyle` |
| Hour hand | Classic, Hollow or Fill. | `"fill"` | `background.widgets.clock.cookie.hourHandStyle` |
| Minute hand | Classic, Thin, Medium or Bold. | `"medium"` | `background.widgets.clock.cookie.minuteHandStyle` |
| Second hand | Classic, Line or Dot. | `"dot"` | `background.widgets.clock.cookie.secondHandStyle` |
| Date style | Bubble, Border or Rect. | `"bubble"` | `background.widgets.clock.cookie.dateStyle` |


**Quote**

| Row | What it does | Default | Key |
|---|---|---|---|
| Enable | Shows a quote under the clock. | `false` | `background.widgets.clock.quote.enable` |
| Quote | The quote text. | `""` | `background.widgets.clock.quote.text` |


**Widget: Weather**

| Row | What it does | Default | Key |
|---|---|---|---|
| Enable | Shows the weather on the desktop. Needs `curl` and network access, like the bar weather. | `false` | `background.widgets.weather.enable` |
| Placement | Draggable, Least busy or Most busy. | `"free"` | `background.widgets.weather.placementStrategy` |


Other background options that are `config.json` only: `background.hideWhenFullscreen`, `background.parallax.autoVertical`, `background.parallax.widgetsFactor`, `background.widgets.clock.cookie.dateInClock`, `background.widgets.clock.x/y`, `background.widgets.weather.x/y`, `background.wallpaperPath`, `background.thumbnailPath`.

## Themes

**Infinity Suite > Themes.** A list of links:

| Row | Opens |
|---|---|
| Theme store | [Theme store](../theme-store.md): community and local theme packs. |
| Colors and dark theme | [Colors](wallpaper-and-style.md#colors). |
| Settings style | [Settings style](#settings-style). |
| Wallpaper Styles | [Background](#desktop-clock--widgets-background). |
| Font style | [Font style](#font-style). |
| Lock screen clock style | [Clock styles](#clock-styles). |
| Desktop clock style | [Clock styles](#clock-styles). |
| Quick settings panel | [QS Panel](#qs-panel). |

The page has no options of its own.

![The Themes page](../images/settings-themes.png)

## Settings style

**Infinity Suite > Themes > Settings style.** The look of the Settings app itself. It also opens when you click the round picture next to the search bar.

![The Settings style page](../images/settings-style-page.png)


| Row | What it does | Default | Key |
|---|---|---|---|
| Choose a profile picture | Picture file next to the search bar. Uses `kdialog` to choose. Empty = `~/.face` when it exists, otherwise your initial. **Use the default picture** clears it. | `""` | `appearance.settingsStyle.avatarPath` |
| Show random contextual messages | Random, time-based greetings above the Settings search bar. | `true` | `appearance.settingsStyle.greetings` |
| Show animated settings header | Wallpaper banner with the device name under the search bar. | `true` | `appearance.settingsStyle.header` |
| Blur the header image | Blurs the banner. Also toggled by a long press or right click on it. | `false` | `appearance.settingsStyle.headerBlur` |
| Animations | Page transitions, list fade-in and springy overscroll in the Settings app. | `true` | `appearance.settingsStyle.motion` |
| Random colors for settings icons | Random colour for each category icon. | `false` | `appearance.settingsStyle.iconRandomColors` |
| Settings icons style | Solid bg + White icon, Gradient bg + White icon, Alpha bg + Color icon, Accent outline + Accent icon, Solid outline + Solid icon, Colored icon (No bg), Disabled (Accent color). | `0` | `appearance.settingsStyle.iconStyle` |
| Settings icons corner style | Round or Squarish. | `0` | `appearance.settingsStyle.iconCorner` |
| Name in the greetings | Name used in the greetings. Empty = the full name of your account. | `""` | `appearance.settingsStyle.displayName` |


Two related options are only in `config.json`: `appearance.settingsBadges` (coloured category badges, default `true`) and `appearance.settingsRowIcons` (leading icons on switch and slider rows, default `false`).

## Font style

**Infinity Suite > Themes > Font style.** Seven text fields, each takes a font family name that must be installed. An unknown name makes Qt fall back to a default font. Changes apply at once.


| Row | What it does | Default | Key |
|---|---|---|---|
| Main font | Font for general interface text. | `"Google Sans Flex"` | `appearance.fonts.main` |
| Numbers font | Font for numbers. | `"Google Sans Flex"` | `appearance.fonts.numbers` |
| Title font | Font for headings and titles. | `"Google Sans Flex"` | `appearance.fonts.title` |
| Monospace font | Font for code and terminals. | `"JetBrains Mono NF"` | `appearance.fonts.monospace` |
| Nerd font icons | Font used for Nerd Font icons. | `"JetBrains Mono NF"` | `appearance.fonts.iconNerd` |
| Reading font | Font for long text blocks. | `"Readex Pro"` | `appearance.fonts.reading` |
| Expressive font | Font for decorative text. | `"Space Grotesk"` | `appearance.fonts.expressive` |


The default fonts (Google Sans Flex, JetBrains Mono NF, Readex Pro, Space Grotesk) must be installed separately. See [troubleshooting](../troubleshooting.md#fonts-or-icons-are-missing).

## Buttons

**Infinity Suite > Buttons.** The on-screen display and the shortcut cheat sheet.


| Row | What it does | Default | Key |
|---|---|---|---|
| On-screen display > Timeout (ms) | Milliseconds an on-screen indicator stays. | `1000` | `osd.timeout` |
| Cheat sheet > Super key symbol | Symbol drawn for the Super key. You can also edit the value in `config.json`. | `""` | `cheatsheet.superKey` |
| Use macOS-like symbols for mods keys | macOS-like symbols for modifier keys. | `false` | `cheatsheet.useMacSymbol` |
| Use symbols for function keys | Symbols for function keys. | `false` | `cheatsheet.useFnSymbol` |
| Use symbols for mouse | Symbols for mouse buttons and scrolling. | `false` | `cheatsheet.useMouseSymbol` |
| Split buttons | Draws each key of a combination as its own keycap. | `false` | `cheatsheet.splitButtons` |
| Keybind font size | Font size of key names. | `Appearance.font.pixelSize.smaller` | `cheatsheet.fontSize.key` |
| Description font size | Font size of the descriptions. | `Appearance.font.pixelSize.smaller` | `cheatsheet.fontSize.comment` |


Symbols need a Nerd Font to draw. No external tools, no administrator rights.

## Tools (Overlays and tools)

**Infinity Suite > Tools.** The page title is "Overlays and tools".

![The Overlays and tools page](../images/settings-tools.png)


| Row | What it does | Default | Key |
|---|---|---|---|
| Overlay: General > Enable opening zoom animation | Zoom animation when the overlay opens. | `true` | `overlay.openingZoomAnimation` |
| Overlay: General > Darken screen | Darkens the screen behind the overlay. | `true` | `overlay.darkenScreen` |
| Overlay: Crosshair > Crosshair code | Crosshair definition in Valorant's code format. **Open editor** opens the web editor. Press Super+G to open the overlay and pin the crosshair (the shortcut is bound in your Hyprland config to the `overlayToggle` global shortcut). | `"0;P;d;1;0l;10;0o;2;1b;0"` | `crosshair.code` |
| Overlay: Floating Image > Image source | URL or file of the floating image widget. | see [configuration](../configuration.md) | `overlay.floatingImage.imageSource` |
| Region selector > Hint target regions > Windows | Hints window regions. | `true` | `regionSelector.targetRegions.windows` |
| Region selector > Hint target regions > Layers | Hints layer-shell regions. | `false` | `regionSelector.targetRegions.layers` |
| Region selector > Hint target regions > Content | Image-like parts of the screen found with a local image-processing algorithm. No AI. Might not always be accurate. | `true` | `regionSelector.targetRegions.content` |
| Region selector > Google Lens | Rectangular selection or Circle to Search. | `false` | `search.imageSearch.useCircleSelection` |
| Region selector > Rectangular selection > Show aim lines | Aim lines in rectangular selection. | `true` | `regionSelector.rect.showAimLines` |
| Region selector > Circle selection > Stroke width | Stroke width of Circle to Search. | `6` | `regionSelector.circle.strokeWidth` |
| Region selector > Circle selection > Padding | Padding around a Circle to Search selection. | `10` | `regionSelector.circle.padding` |
| Wallpaper selector > Use system file picker | Uses the system file picker instead of the built-in selector. | `false` | `wallpaperSelector.useSystemFileDialog` |


Region selector actions use external tools: `grim` (capture), `magick` (ImageMagick, cropping), `wl-copy` (wl-clipboard), `tesseract` (text recognition), `swappy` or `satty` (annotation, see `regionSelector.annotation.useSatty`), `wf-recorder` (screen recording), and `curl` with `jq` for image search. **Image search uploads the cropped picture to a public file host (`uguu.se`) and opens the search engine with its address.** Do not use it on private content. A missing tool disables only that action. See the [tour](../tour.md#region-selector-and-screenshots).

## Navigation

**Infinity Suite > Navigation.** Dock and overview.

![The Navigation page](../images/settings-navigation.png)


| Row | What it does | Default | Key |
|---|---|---|---|
| Dock > Enable | Shows the dock. | `false` | `dock.enable` |
| Dock > Hover to reveal | Reveals the dock when you hover its edge. When off it appears only on an empty workspace. | `true` | `dock.hoverToReveal` |
| Dock > Pinned on startup | Keeps the dock visible when the shell starts. | `false` | `dock.pinnedOnStartup` |
| Dock > Tint app icons | Tints dock icons. | `true` | `dock.monochromeIcons` |
| Overview > Enable | Enables the workspace overview. | `true` | `overview.enable` |
| Overview > Center icons | Centres app icons on the window previews. | `true` | `overview.centerIcons` |
| Overview > Scale (%) | Window preview scale. The spin box shows a percentage; the file stores a fraction (18 % = 0.18). | `0.18` | `overview.scale` |
| Overview > Rows | Rows of workspaces. | `2` | `overview.rows` |
| Overview > Columns | Columns of workspaces. | `5` | `overview.columns` |
| Overview > Horizontal order | Left to right (`false`) or Right to left (`true`). | `false` | `overview.orderRightLeft` |
| Overview > Vertical order | Top-down (`false`) or Bottom-up (`true`). | `false` | `overview.orderBottomUp` |


`config.json` only: `dock.height`, `dock.hoverRegionHeight`, `dock.pinnedApps`, `dock.ignoredAppRegexes`.

## Notification

The **Notification** tile opens [Notifications](notifications.md).

## Misc

**Infinity Suite > Misc.** An index with four links: **Services**, **General**, **Advanced** and **Edge light**.

## Edge light

**Infinity Suite > Misc > Edge light** (also linked from Notifications). A light that runs around the screen edge when a notification arrives. The page opens with a preview of the screen. See [edge light](../features/edge-light.md).

![The Edge light page](../images/settings-edge-light.png)


| Row | What it does | Default | Key |
|---|---|---|---|
| Enable | Runs a light around the screen edge when a notification arrives. See [edge light](../features/edge-light.md). | `false` | `edgeLight.enable` |
| Pulse count | Number of pulses (1 to 5). | `3` | `edgeLight.pulseCount` |
| Stroke width (px) | Line width in pixels (2 to 32). | `8` | `edgeLight.strokeWidth` |
| Corner radius (px) | Corner radius in pixels. Only in the frame style. | `22` | `edgeLight.cornerRadius` |
| Render style | Default (left/right) or Frame (all sides). | `"default"` | `edgeLight.style` |
| Animation effect | Standard (`none`), Breathing, Wave, Sparkle, Chase or Comet. | `"none"` | `edgeLight.effect` |
| Color mode | Accent color (Default), Notification color, Wallpaper color, Rainbow color or Custom color. | `"accent"` | `edgeLight.colorMode` |
| Custom color | Hex color such as `#ff4081`. | `"#ffffff"` | `edgeLight.customColor` |
| Stay dark in Do Not Disturb | Stays dark while Do Not Disturb is on. | `true` | `edgeLight.skipWhenSilent` |
| Only while the screen is locked | Plays only while the screen is locked. | `false` | `edgeLight.onlyWhenLocked` |
| Also over fullscreen windows | Also plays over fullscreen windows. | `true` | `edgeLight.overFullscreen` |


Requirements: none.

## Services

**Infinity Suite > Misc > Services.** Settings of background services.


| Row | What it does | Default | Key |
|---|---|---|---|
| AI > System prompt | System prompt sent to the AI model. Placeholders `{DISTRO}`, `{DE}`, `{DATETIME}`, `{WINDOWCLASS}` are filled in. | see [configuration](../configuration.md) | `ai.systemPrompt` |
| Music Recognition > Total duration timeout (s) | Needs `songrec`. Without it a notification says it could not recognise music and to install it. | `16` | `musicRecognition.timeout` |
| Music Recognition > Polling interval (s) | Seconds between recognition attempts. | `4` | `musicRecognition.interval` |
| Networking > User agent | User agent sent to web services that require one. | see [configuration](../configuration.md) | `networking.userAgent` |
| Resources > Polling interval (ms) | Milliseconds between CPU and memory samples. | `3000` | `resources.updateInterval` |
| Save paths > Video Recording Path | Folder for recordings. Default: your Videos folder. | `Directories.videos.replace("file://","")` | `screenRecord.savePath` |
| Save paths > Screenshot Path (leave empty to just copy) | Folder for screenshots. Empty = only copy to the clipboard. | `""` | `screenSnip.savePath` |
| Search > Use Levenshtein distance-based algorithm instead of fuzzy | Better with many typos, but results can be odd and acronyms may not work ("GIMP" might not find the paint program). | `false` | `search.sloppy` |
| Search > Prefixes > Action | Prefix for actions. | `"/"` | `search.prefix.action` |
| Search > Prefixes > Clipboard | Prefix for clipboard history. | `";"` | `search.prefix.clipboard` |
| Search > Prefixes > Emojis | Prefix for emojis. | `":"` | `search.prefix.emojis` |
| Search > Prefixes > Math | Prefix for calculations. | `"="` | `search.prefix.math` |
| Search > Prefixes > Shell command | Prefix for shell commands. | `"$"` | `search.prefix.shellCommand` |
| Search > Prefixes > Web search | Prefix for web search. | `"?"` | `search.prefix.webSearch` |
| Search > Web search > Base URL | Search URL prefix for web search. | `"https://www.google.com/search?q="` | `search.engineBaseUrl` |
| Weather > Enable GPS based location | Uses your location through a location service (GeoClue). It may take a few seconds to update. | `true` | `bar.weather.enableGPS` |
| Weather > Fahrenheit unit | Fahrenheit and US units instead of metric. | `false` | `bar.weather.useUSCS` |
| Weather > City name | City name, used when `enableGPS` is off. | `""` | `bar.weather.city` |
| Weather > Polling interval (m) | Minutes between weather updates. | `10` | `bar.weather.fetchInterval` |


The AI chat itself (models, API keys) is configured in the left sidebar. `ai.tool`, `ai.extraModels`, `search.excludedSites`, `search.nonAppResultDelay`, `search.prefix.app`, `search.prefix.showDefaultActionsWithoutPrefix` and `search.imageSearch.imageSearchEngineBaseUrl` exist only in `config.json`.

## General

**Infinity Suite > Misc > General.**


| Row | What it does | Default | Key |
|---|---|---|---|
| Audio > Earbang protection | Limits sudden volume jumps and the maximum volume. | `false` | `audio.protection.enable` |
| Audio > Max allowed increase | Largest volume step (in %) allowed at once. | `10` | `audio.protection.maxAllowedIncrease` |
| Audio > Volume limit | Highest volume (in %) allowed. | `99` | `audio.protection.maxAllowed` |
| Battery > Low warning | Battery level in percent for the low warning. | `20` | `battery.low` |
| Battery > Critical warning | Battery level in percent for the critical warning. | `5` | `battery.critical` |
| Battery > Automatic suspend | Suspends the computer when the battery is almost empty and not charging. | `true` | `battery.automaticSuspend` |
| Battery > at | Battery level in percent at which automatic suspend happens. | `3` | `battery.suspend` |
| Battery > Full warning | Level in percent for the battery-full notification. 101 turns it off. | `101` | `battery.full` |
| Language > Interface Language | Auto (System) follows your locale. Other values are translation files in `translations/`. | `"auto"` | `language.ui` |
| Language > Generate translation with Gemini | Type a locale code (for example `fr_FR`) and press Generate. Runs `scripts/ai/gemini-translate.sh`, takes about two minutes and needs a Gemini API key. Do not close the window while it runs. | `"auto"` | `language.ui` |
| Policies > AI | No, Yes or Local only. | `1` | `policies.ai` |
| Policies > Weeb | No, Yes or Closet. | `1` | `policies.weeb` |
| Sounds > Battery | Plays a sound when the battery is low or full. | `false` | `sounds.battery` |
| Sounds > Pomodoro | Plays a sound when a timer or Pomodoro phase ends. | `false` | `sounds.pomodoro` |
| Time > Second precision | Clocks show seconds accurately. | `false` | `time.secondPrecision` |
| Time > Format | 24h, 12h am/pm or 12h AM/PM. | `"hh:mm"` | `time.format` |
| Work safety > Hide clipboard images copied from sussy sources | Hides clipboard images in the overview search when the network name matches a network keyword and the entry matches a link keyword. | `false` | `workSafety.enable.clipboard` |
| Work safety > Hide sussy/anime wallpapers | Hides the wallpaper when its path contains a file keyword and the current network name contains a network keyword. | `false` | `workSafety.enable.wallpaper` |


Changing the time format also edits the time variable in `~/.config/hypr/hyprlock.conf` so Hyprlock matches.

## Advanced

**Infinity Suite > Misc > Advanced.** Colour generation.


| Row | What it does | Default | Key |
|---|---|---|---|
| Color generation > Shell & utilities | Colour the shell and GTK apps from the wallpaper. | `true` | `appearance.wallpaperTheming.enableAppsAndShell` |
| Color generation > Qt apps | Also colour Qt and KDE apps. Needs `enableAppsAndShell`. | `true` | `appearance.wallpaperTheming.enableQtApps` |
| Color generation > Terminal | Colour the terminal. Needs `enableAppsAndShell`. | `true` | `appearance.wallpaperTheming.enableTerminal` |
| Color generation > Force dark mode in terminal | Always generate a dark terminal palette. Ignored when terminal theming is off. | `false` | `appearance.wallpaperTheming.terminalGenerationProps.forceDarkMode` |
| Color generation > Terminal: Harmony (%) | How strongly terminal colours are pulled toward the wallpaper colour. The file stores a fraction (60 % = 0.6). | `0.6` | `appearance.wallpaperTheming.terminalGenerationProps.harmony` |
| Color generation > Terminal: Harmonize threshold | Hue distance threshold for terminal colour harmonising. | `100` | `appearance.wallpaperTheming.terminalGenerationProps.harmonizeThreshold` |
| Color generation > Terminal: Foreground boost (%) | Extra contrast for the terminal foreground. The file stores a fraction (35 % = 0.35). | `0.35` | `appearance.wallpaperTheming.terminalGenerationProps.termFgBoost` |


## Team

**Infinity Suite > Team.** The page title is "About Team". It credits the projects this desktop stands on: Project Infinity X (the ROM and the visual identity this desktop follows), end-4's dotfiles (the Quickshell shell this desktop is a fork of, GPL-3.0) and Quickshell (the toolkit). It carries the notice that this is an unofficial desktop in the style of Project Infinity X, with links to their sites. No options.

## Interface (index page)

`InterfaceConfig` is a page that lists QS Panel, Navigation, Buttons, Notifications, Overlays and tools, and Font style. It is not linked from the hub; you can open it with `II_SETTINGS_PAGE=InterfaceConfig`. It has no options of its own.
