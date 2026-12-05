# Project InfinityX Desktop

An unofficial, community desktop for Arch-based Linux distributions, styled after the Android custom ROM **Project Infinity X**. It is a [Quickshell](https://quickshell.org) (QML) shell for [Hyprland](https://hypr.land): a top bar, a dock, sidebars with an Android-style quick settings panel, notifications, on-screen displays, a lock screen, an overview, a wallpaper picker, a Settings app modelled on Android 17 Settings, and more.

> **Unofficial project.** Project InfinityX Desktop is a community project. It is not affiliated with, endorsed by, or maintained by the Project Infinity X team. The names "Project Infinity X" and "Infinity X", and their artwork, belong to their owners. This project only follows their visual style.

![The Settings app with the Infinity Suite hub](docs/images/settings-home.png)

## Status

**Early.** Expect breakage: options move, pages change and things stop working after an update. Read [troubleshooting](docs/troubleshooting.md) and report what you find. Options and file formats may change without notice.

## What is in it

- **Bar, dock and panels.** A bar that can sit on any edge, with a network traffic monitor and a battery bar. An optional dock. Left and right sidebars. See the [tour](docs/tour.md).
- **Quick settings.** An Android-style panel with editable tiles, sliders and a header image. See [quick settings](docs/features/quick-settings.md).
- **Notifications and edge light.** Pop-ups, Do Not Disturb, and a light that runs around the screen edge when a notification arrives. See [edge light](docs/features/edge-light.md).
- **Lock screen.** Many clock styles, widgets, weather effects and an iOS-style depth effect. See [lock screen](docs/features/lock-screen.md).
- **Desktop clock and widgets.** Clock styles on the wallpaper, a quote and a weather widget. See [desktop clock](docs/features/desktop-clock.md).
- **Animated wallpapers.** Layered wallpapers that drift slowly. See [animated wallpapers](docs/animated-wallpapers.md).
- **Settings app.** Modelled on Android 17 Settings, with the **Infinity Suite** customisation hub. See [Settings](docs/settings/index.md).
- **Theme store.** Browse, install and apply community themes, import a zip, export your look. See [theme store](docs/theme-store.md).
- **Phone integration.** Phone Hub shows your phone's notifications, apps and files on the desktop (needs a separate project). See [Phone Hub](docs/features/phone-hub.md).
- **Overview, wallpaper picker, session screen, on-screen keyboard, cheat sheet, overlay widgets, region selector.** All in the [tour](docs/tour.md).

![Theme store](docs/images/settings-theme-store.png)

![Edge light settings](docs/images/settings-edge-light.png)

Two companion projects are published separately: a file manager and a Plymouth boot theme.

## Requirements

An Arch-based distribution, the Hyprland compositor and Quickshell, plus a set of common tools and fonts that individual features use. Missing tools only disable the feature that needs them. The full list and the steps are in the [installation guide](../docs/installation.md).

## Documentation

- [Documentation index](docs/README.md)
- [Installation](../docs/installation.md)
- [A tour of the desktop](docs/tour.md) (every panel, how to open it, shortcuts and IPC)
- [The Settings app](docs/settings/index.md) and its pages: [Network](docs/settings/network.md), [Connected devices](docs/settings/connected-devices.md), [Display](docs/settings/display.md), [Wallpaper & style](docs/settings/wallpaper-and-style.md), [Apps](docs/settings/apps.md), [Notifications](docs/settings/notifications.md), [Sound](docs/settings/sound.md), [Battery](docs/settings/battery.md), [Storage](docs/settings/storage.md), [Security & privacy](docs/settings/security.md), [System](docs/settings/system.md), [About](docs/settings/about.md), [Infinity Suite](docs/settings/infinity-suite.md)
- [Theme store](docs/theme-store.md) and [theme packs](docs/theme-packs.md)
- Features: [edge light](docs/features/edge-light.md), [bar indicators](docs/features/bar-indicators.md), [animated wallpapers](docs/features/animated-wallpapers.md), [lock screen](docs/features/lock-screen.md), [desktop clock](docs/features/desktop-clock.md), [quick settings](docs/features/quick-settings.md), [Phone Hub](docs/features/phone-hub.md)
- [Configuration reference](docs/configuration.md) (`config.json`, every option)
- [Troubleshooting](docs/troubleshooting.md)
- [Development](docs/development.md) and the [Settings UI kit](docs/settings-ui-kit.md)
- [Contributing](CONTRIBUTING.md)

## Language

The interface is officially available in **English, Romanian, German, Spanish and Russian**. Other languages inherited from the upstream shell are included as they are and may be incomplete. Source strings, code comments and documentation are English. A stray Romanian word may still turn up from the project's early days; please report it. See [docs/translating.md](docs/translating.md).

## Credits

- **[end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)** ("illogical-impulse"), licensed GPL-3.0. This shell is a fork of it and would not exist without that work.
- **Project Infinity X**, the Android custom ROM whose visual style this desktop follows. See [projectinfinity-x.com](https://projectinfinity-x.com). Unofficial and not affiliated.
- **[Quickshell](https://quickshell.org)**, the toolkit the shell is written with.
- **[Hyprland](https://hypr.land)**, the compositor it runs on.

## Licence

GPL-3.0, like the project it is forked from. Contributions are accepted under the same licence. See [CONTRIBUTING.md](CONTRIBUTING.md).
