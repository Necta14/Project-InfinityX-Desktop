# Settings UI kit

The Settings app (`settings.qml`, pages in `modules/settings/`) follows Android 16/17 Settings as
shipped by Project Infinity X ("expressive" SettingsLib). Build pages ONLY from the pieces below so
every screen looks like the same app. See them all live: `II_SETTINGS_PAGE=KitGallery`
(`modules/settings/KitGallery.qml` is the reference usage of every component).

## Page anatomy (top to bottom, like the phone)
1. (optional) `SettingsTopIntro` — one paragraph about the page.
2. (optional) `SettingsMainSwitch` — when the whole page is one feature ("Use Night Light").
3. (optional) a hero: `SettingsHeader`, `SettingsUsageBar`, a preview, a `SettingsBanner`.
4. `ContentSection`s — a small category title and a group of rows. One idea per row:
   title (what) + summary (current value or one-line explanation). No chevrons, no keycaps,
   no inline buttons in rows, no icons on ordinary rows (icons only on link rows that are
   destinations, like the phone's sub-pages).
5. (optional) `SettingsFooter` — longer explanation at the very end.

A page is a `ContentPage { forceWidth: true ... }`. Do not set widths, colours or radii on rows.
Sections are separated by the page's own spacing; never add spacers or separators.

## Rows (children of a `ContentSection`; the section draws the rounded card behind each)
| Android | Here | Notes |
|---|---|---|
| Preference (opens a page / runs an action) | `SegmentedRow { icon; title; subtitle; onClicked }` | subtitle = current value when there is one |
| SwitchPreference | `ConfigSwitch { text; checked; onCheckedChanged; StyledToolTip { text: "summary" } }` | the tooltip child is shown as the summary |
| PrimarySwitchPreference (open + toggle) | `SettingsTwoTargetRow { icon; text; summary; checked; onClicked; onToggled }` | Wi-Fi, Bluetooth, Night Light |
| ListPreference (dialog with radio list) | `ContentSubsection { title; ConfigSelectionArray { currentValue; onSelected; options: [{displayName, value}] } }` | the row shows the current choice as summary |
| Slider / SeekBarPreference | `SettingsSliderRow { text; icon; valueText; value; from; to; stepSize; onMoved }` | `iconInteractive` + `onIconClicked` for mute |
| integer SeekBar with -/+ | `ConfigSpinBox { text; value; from; to; stepSize; onValueChanged }` | |
| SelectorWithWidgetPreference (radio in place) | `SettingsRadioRow { text; summary; checked; onClicked }` | for 2-5 exclusive choices that deserve explanations |
| EditTextPreference | `ContentSubsection { title; ConfigTextField { text; placeholderText; onTextChanged } }` | |
| app / device row | `SegmentedRow { appIconName: "<icon theme name>"; title; subtitle }` | trailing children allowed (e.g. a status text) |

`SegmentedRow` takes trailing children (declared inside it); keep them to a status text or one
small icon. A row that is only informative: `interactive: false`.

## Blocks (children of the page; they draw themselves)
- `SettingsMainSwitch { text; checked; onToggled }`
- `SettingsHeader { appIconName | icon; title; summary }` — entity/intro header, centred.
- `SettingsActionButtons { actions: [{ icon, label, enabled, danger, run }] }` — 2-4 actions (app info).
- `SettingsUsageBar { usedText; usedLabel; totalText; fraction | segments: [{fraction, color}] }`
- `SettingsBanner { icon; title; text; primaryLabel; secondaryLabel; tone; onPrimaryClicked; onSecondaryClicked }`
- `SettingsSearchField { text; placeholder }`, `SettingsFilterChips { options: [{label, value, icon}]; current; onSelected }`
- `SettingsEmptyState { icon; title; text }`, `SettingsFooter { text }`, `SettingsTopIntro { text }`
- Buttons: `M3Button { variant: "filled"|"tonal"|"outlined"|"text"; label; iconName; danger; size }`
- Dialogs: `SettingsDialog { title; showAccept; acceptText; onAccepted; <content> }` — `open()` it.
- Loading: `MaterialLoadingIndicator` centred, or a `SegmentedRow` with subtitle "Loading…".

Colours: only `Appearance.colors.*` / `Appearance.m3colors.*`. Card colour is
`Appearance.colors.colSettingsCard`. Text: `StyledText` with `Appearance.typescale.<role>.size`.
Icons: `MaterialSymbol { text: "<material symbol name>"; iconSize: 24 }`.

## Navigation
- Pages are listed in the `pages` array of `settings.qml`. Top-level ones show on the home list;
  the others carry `suite: true` (hidden from the home list) and `parent: "<PageFile>"`.
- A page asks for navigation with signals it declares itself:
  `signal openPage(string name)`, `signal openPageWith(string name, var args)`,
  `signal openLabel(string name, string label)` (opens the page scrolled to that row), `signal goBack()`.
  `name` is the page file name without `.qml`. Back returns along the path taken and restores the scroll.
- Arguments arrive in `pageArgs` (a plain object, `{}` when opened without). A page can name itself
  with `pageTitle: "..."` (an app's info page) and add toolbar actions:
  `headerActions: [{ icon: "search", tooltip: "...", run: () => {...} }]` (at most two; put the rest
  in a menu or on the page).
- Headless: `II_SETTINGS_PAGE=<PageFile>` and `II_SETTINGS_ARGS='<json>'` open a page directly with arguments.

## Information architecture (mirrors the phone; file names are fixed)
Home list: Infinity Suite · Network & internet (`NetworkConfig`), Connected devices
(`BluetoothConfig`) · Display (`DisplayConfig`), Wallpaper & style (`WallpaperStyleConfig`), Apps
(`AppsConfig`), Notifications (`NotificationsConfig`), Sound (`SoundConfig`) · Battery
(`PowerConfig`), Storage (`StorageConfig`) · Security & privacy (`SecurityConfig`) · System
(`SystemConfig`), About (`About`).

Sub-pages already registered in `settings.qml` (create the file to make one exist):
- Network: `WifiConfig`, `WifiDetailsConfig`, `VpnConfig`, `HotspotConfig`
- Connected devices: `BluetoothDeviceConfig`, `ConnectionPrefsConfig`
- Display: `NightLightConfig`, `DarkThemeConfig`, `MonitorConfig`
- Apps: `AppsAllConfig`, `AppInfoConfig`, `DefaultAppsConfig`, `AutostartConfig`, `AppSourcesConfig`
- Battery: `BatterySaverConfig`, `ChargingConfig`; Storage: `StorageCategoryConfig`
- Security: `FingerprintConfig`; System: `UpdatesConfig`, `DateTimeConfig`, `LanguagesConfig`, `KeyboardConfig`, `ResetConfig`
- Wallpaper & style: `WallpaperPickerConfig`, `WallpaperPreviewConfig`, `ColorsConfig`
- Infinity Suite: `ThemesConfig` → `ThemeStoreConfig`, `ThemeDetailConfig`, `SettingsStyleConfig`; `EdgeLightConfig`; the older suite pages.
Need another page? Do not edit `settings.qml`; report the entry you need.

## Desktop adaptation rules
- Keep the phone's order, wording and grouping wherever the concept exists on a Linux desktop; drop
  what does not exist (SIM, NFC, work profile) instead of inventing a stand-in.
- Summaries state the live value ("Connected to HomeWifi", "12 apps", "48% - about 3 h left").
- Never block the UI: every external command runs in a `Process`; show the previous value or
  "Loading…" until it answers. Nothing may poll while the page is not shown (timers bound to the
  page's lifetime; a page is unloaded when the user leaves it).
- Anything that needs root goes through `pkexec` on an explicit user action, never automatically.
- If a tool is missing (`nmcli`, `bluetoothctl`, `flatpak`…), hide the row or show an empty state that says so.
