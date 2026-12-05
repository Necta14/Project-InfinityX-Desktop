# Development

How the shell is built and how to work on it. For the rules of sending changes see [CONTRIBUTING.md](../CONTRIBUTING.md).

## Contents

- [Repository layout](#repository-layout)
- [How the shell is structured](#how-the-shell-is-structured)
- [Options and the config file](#options-and-the-config-file)
- [The Settings UI kit](#the-settings-ui-kit)
- [Adding a Settings page](#adding-a-settings-page)
- [Running and reloading](#running-and-reloading)
- [Headless testing and screenshots](#headless-testing-and-screenshots)
- [Translations](#translations)
- [Code conventions](#code-conventions)

## Repository layout

The shell folder is a Quickshell configuration. When installed it is `~/.config/quickshell/infinityx`.

```
shell.qml                entry point of the shell: loads the panel families
settings.qml             the Settings app (its own window, own entry point)
phonehub.qml             the Phone Hub window
welcome.qml              first-run welcome window
GlobalStates.qml         shared open/closed state of panels, workspace-number shortcut
ReloadPopup.qml          "Reload failed / reloaded" popup
killDialog.qml           dialog for conflicting programs
panelFamilies/           which panels load: IllogicalImpulseFamily.qml (ii), WaffleFamily.qml
modules/
  common/                Config.qml, Appearance.qml, Directories.qml, Persistent.qml, Icons.qml,
                         functions/ (string, colour, file helpers), models/, utils/, widgets/, panels/lock/
  ii/                    the Android-style panels: bar, verticalBar, dock, sidebarLeft, sidebarRight,
                         overview, lock, onScreenDisplay, overlay, regionSelector, cheatsheet, ...
  waffle/                the Windows-style panels
  settings/              the pages of the Settings app
  phonehub/              pages of Phone Hub
  osdlab/                a gallery of alternative OSD styles (development tool)
services/                singletons: Audio, Battery, Network, Notifications, Wallpapers, Weather, ThemeStore, ...
scripts/                 helper programs (colours, themes, images, settings, storage, phonehub, ...)
assets/                  icons, images, shaders
defaults/                default AI prompts
translations/            JSON translation files
extras/theme-store-repo/ skeleton of the community theme catalog repository
docs/                    this documentation
tools/                   development scripts, such as shot-settings.sh (in the public repository layout)
*-preview.qml            small headless test windows for panels that cannot run in a plain window
```

## How the shell is structured

- **Panel families.** `shell.qml` loads one family according to `panelFamily`: `ii` (default) or `waffle`. A family is a list of `PanelLoader`s, one per panel. A panel with an `extraCondition` (the dock, the edge light, the vertical bar) loads only when it is wanted.
- **Modules.** Each panel is a folder in `modules/ii/` with a root file that creates the layer-shell windows and registers its `IpcHandler` and `GlobalShortcut`s. The [tour](tour.md) lists them.
- **Services.** Singletons in `services/` hold state and talk to the system: `Audio` (PipeWire), `Battery` (UPower), `Network` (nmcli), `Notifications`, `Wallpapers`, `Weather`, `NetworkTraffic`, `Hyprsunset`, `ThemeStore`, `Updates`, `Ai`, and more. Panels bind to their properties.
- **Widgets.** `modules/common/widgets/` has the reusable controls: buttons, switches, sliders, `ContentPage`, `ContentSection`, the Settings kit, Material shapes and the clock faces.
- **Colours and sizes.** `Appearance.qml` exposes the Material 3 colour roles (`Appearance.colors.*`, `Appearance.m3colors.*`), fonts, rounding and animation curves. Never hard-code a colour; use a role so themes and dark mode keep working.
- **Colour generation.** `scripts/colors/switchwall.sh` picks the wallpaper, runs the Material colour generator and writes `generated/colors.json`, which `MaterialThemeLoader` loads.
- **Persistent state.** `Persistent.qml` keeps UI state (open overlay widgets, sidebar tab) in `states.json`, separate from the user's `config.json`.

## Options and the config file

Add an option in `modules/common/Config.qml`:

```qml
property JsonObject myFeature: JsonObject {
    property bool enable: false   // short comment: what it does
    property int size: 12
}
```

Read it as `Config.options.myFeature.enable`; write by assigning to it. Give every option a default and a short comment. Then [regenerate the reference](#documenting-an-option) in the configuration page.

### Documenting an option

[configuration.md](configuration.md) lists every option with its default and description. Keep it in step with `Config.qml`: when you add, remove or rename an option, update the table, and add the row to the Settings page doc that shows it.

## The Settings UI kit

Pages are built only from the pieces of the Settings UI kit so the app looks like one app. It is documented in [settings-ui-kit.md](settings-ui-kit.md): page anatomy, row types, blocks and rules. A living style guide opens with:

```
II_SETTINGS_PAGE=KitGallery qs -p ~/.config/quickshell/infinityx/settings.qml
```

## Adding a Settings page

1. Create `modules/settings/MyPageConfig.qml` as a `ContentPage { forceWidth: true ... }`. Follow the kit: an optional intro, optional main switch, then `ContentSection`s with `ConfigSwitch`, `ConfigSpinBox`, `ConfigSelectionArray`, `SegmentedRow` and so on. Use `Translation.tr("...")` for every visible string.
2. Add the page to the `pages` array in `settings.qml`. A home-list page has a `group`, `name`, `subtitle`, `icon`, `key` and `component`. A sub-page has `suite: true` and a `parent` (the page "back" returns to). The array order is the page index used by the search index.
3. Link it: add a `SegmentedRow` with `onClicked: page.openPage("MyPageConfig")` to its parent page, or a tile to `SuiteHub.qml`.
4. Regenerate the search index: `python3 scripts/settings/gen-search-index.py`. It scans the pages for translated `title:` and `text:` strings.
5. Test it headless (below) and add it to the docs: a section in the right file of `docs/settings/`, with every row, default, key and requirement.

If a page runs a program, call it through `Quickshell.Io.Process` with an argument array (no shell strings built from user data), check that the tool exists and degrade gracefully when it does not. Anything that needs administrator rights must go through `pkexec` or a terminal the user can see, only after a click and a confirmation.

## Running and reloading

- The shell reloads by itself when a file changes. Watch the result with `qs -c infinityx log`.
- A reload error keeps the old version running; see [troubleshooting](troubleshooting.md#a-reload-failed).
- The Settings app and Phone Hub are separate processes: restart them after a change to files they alone use (the shell's reload does not restart them).
- To work on a copy without touching your live shell, run it with another config folder, or run the Settings app with a copy of the configuration (`XDG_CONFIG_HOME=<dir>`), because the apps write `config.json`.
- Run test servers and heavy tools with a memory limit (for example `systemd-run --user --scope -p MemoryMax=1500M ...`).

## Headless testing and screenshots

Window apps (`settings.qml`, `phonehub.qml`, any file with an `ApplicationWindow`) can run inside a headless Wayland compositor (`cage` with the headless backend) and be captured with `grim`. Nothing appears on your desktop. See `tools/shot-settings.sh`: its header explains the variables.

Typical use, with a copy of the configuration:

```
mkdir -p /tmp/shot/cfg && cp -r ~/.config/infinityx /tmp/shot/cfg/
SETTINGS_ROOT=<repo shell folder> SHOT_DIR=/tmp/shot/run EXTRA_ENV="XDG_CONFIG_HOME=/tmp/shot/cfg" \
  tools/shot-settings.sh /tmp/shot/out.png BarConfig 5
```

- The page name is the page file name without `.qml` (`II_SETTINGS_PAGE`).
- Other hooks of `settings.qml`: `II_SETTINGS_SCROLL=<px>`, `II_SETTINGS_LAYOUT=narrow`, `II_SETTINGS_NAV_TO=<page|back>`, `II_SETTINGS_NAV_HOLD=<0..1>`, `II_SETTINGS_ARGS='<json>'`.
- `SHOT_QML=<file>` runs another entry file.
- Layer-shell panels (bar, sidebars, lock screen, overlays) do not run in a plain window. Put their content in a temporary `ApplicationWindow` test file, a `*-preview.qml`, and capture that.
- Simulated keys: `KEYS="wtype -k Shift_L; sleep 0.5; wtype -k Escape"` (the first simulated key is dropped, so warm up first). Mouse clicks cannot be simulated; add an environment hook for states that need a click and document it in a comment.
- Look at the picture. A page that only loads without errors is not finished: check clipped text, overlaps and contrast.
- For screenshots in the documentation, use a neutral configuration (no wallpaper, no personal name or picture, English locale) and check the image for personal data.
- Environment variables of other parts: `II_THEMESTORE_CATALOG`, `II_THEMESTORE_DEST`, `II_THEMESTORE_CACHE`, `II_THEMESTORE_STATE`, `II_THEMESTORE_FAKE` and `II_THEMESTORE_NOAPPLY` redirect or fake the theme store; `PHONEHUB_MOCK=1` shows a fake phone.

## Translations

Source strings are English, written in code inside `Translation.tr("...")`. The official interface languages are English, Romanian, German, Spanish and Russian; other translation files are inherited from upstream and may be incomplete. See [translating.md](translating.md).

## Code conventions

- QML: `Config.options.*` for options, `Appearance.colors.*` for colours, no fixed colours.
- Keep internal ids as they are: the `ii` family name, the `illogical-impulse` keyring attribute, the Quickshell config name `infinityx`.
- External programs through `Process` with argument arrays; check that a tool exists before relying on it.
- Comments in English, short, saying why. No dead code, no TODO lists.
- Python scripts use only the standard library when they can, and have a docstring with their usage.
- Shell scripts quote their variables and never run `sudo` on their own.
- Memory matters: do not poll when nothing is shown (see how `NetworkTraffic` acquires and releases its timer).
