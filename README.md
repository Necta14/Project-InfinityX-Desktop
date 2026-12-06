# Project InfinityX Desktop

A Hyprland desktop for Arch-based distributions, styled after the Android custom ROM
[Project Infinity X](https://projectinfinity-x.com/) and built to work closely with a phone that
runs it. More than a set of dotfiles: a shell, a Settings app modelled on Android's, a customisation
hub, a theme store, a file manager and phone integration that are made to go together.

> **Unofficial project.** This is a community project. It is not affiliated with, endorsed by, or
> maintained by the Project Infinity X team. The Project Infinity X name and artwork belong to their
> owners.

## Status

Early. The desktop runs daily on its author's laptop (CachyOS), and the installer has also been
tested on a clean, plain Arch Linux install. It has only just been opened up, so expect rough edges
on other setups and report them.

## What is in it

| Part | What it is | Where |
|---|---|---|
| **Shell** | A [Quickshell](https://quickshell.org/) (QML) shell: top bar, dock, sidebars with an Android-style quick settings panel, notifications, on-screen displays, lock screen, overview, start menu, wallpaper and theme pickers. Material 3 Expressive look with colours generated from the wallpaper. | [`shell/`](shell/) |
| **Settings** | A Settings app that follows Android 17 Settings page by page (Network & internet, Display, Apps, Battery, Storage...), plus the **Infinity Suite** hub for customisation. | part of the shell, see [`shell/docs/settings/`](shell/docs/settings/index.md) |
| **Theme store** | Community themes, reviewed through pull requests, plus local themes imported from a `.zip`. | [Project-InfinityX-Desktop-Themes](https://github.com/Necta14/Project-InfinityX-Desktop-Themes) |
| **Hyprland configuration** | The compositor setup the shell expects: keybinds, rules, look. | [`hypr/`](hypr/), [docs/hyprland.md](docs/hyprland.md) |
| **File Manager** | A native Qt 6 file manager: tabs, split view, a Dropzone, built-in viewers, the file-chooser portal, the phone as a location. | [Project-InfinityX-Desktop-FileManager](https://github.com/Necta14/Project-InfinityX-Desktop-FileManager) |
| **Phone Hub** | Phone integration (a KDE Connect fork): notifications, files, apps in windows, the phone as a second screen. | [Project-InfinityX-Desktop-PhoneHub](https://github.com/Necta14/Project-InfinityX-Desktop-PhoneHub) |
| **Extras** | Terminal, launcher and colour-template configs, a fastfetch screen, an optional boot theme. | [`config/`](config/), [`fastfetch/`](fastfetch/), [`plymouth/`](plymouth/) |

## Install

Read [docs/installation.md](docs/installation.md) first: it lists exactly what the installer touches,
how backups work and how to undo everything.

```sh
git clone https://github.com/Necta14/Project-InfinityX-Desktop.git
cd Project-InfinityX-Desktop
./install.sh --dry-run   # shows every step, changes nothing
./install.sh
```

The installer also builds the **File Manager** and **Phone Hub** from their repositories (as pacman
packages, a few minutes each); answer no, or pass `--no-filemanager` / `--no-phonehub`, to skip them.

Requirements in short: an Arch-based distribution, Hyprland 0.57 or newer, Quickshell
(`quickshell-git` from the AUR). Everything else is listed, with what each package is for, in the
installation guide.

## Documentation

- [Installation](docs/installation.md) and [Hyprland configuration](docs/hyprland.md)
- [Guided tour of the desktop](shell/docs/tour.md)
- [Settings, page by page](shell/docs/settings/index.md) and the [Infinity Suite](shell/docs/settings/infinity-suite.md)
- [Configuration reference](shell/docs/configuration.md) (every option of `config.json`)
- [Theme store](shell/docs/theme-store.md), [theme packs](shell/docs/theme-packs.md), [animated wallpapers](shell/docs/animated-wallpapers.md)
- [Troubleshooting](shell/docs/troubleshooting.md)
- [Development](shell/docs/development.md), [translating](shell/docs/translating.md), [contributing](shell/CONTRIBUTING.md)

## Languages

The interface is officially available in **English, Romanian, German, Spanish and Russian**.
Other languages inherited from the upstream shell are included as they are and may be incomplete.
Source strings, code comments and documentation are English. The project started as a personal
setup in Romanian, so a stray Romanian word may still turn up: please report it.

## Credits

- The shell is a fork of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)
  (illogical-impulse), GPL-3.0. The fork keeps that licence and the original credits.
- [Project Infinity X](https://github.com/ProjectInfinity-X) for the ROM and the visual identity
  this desktop follows.
- [Quickshell](https://quickshell.org/) and [Hyprland](https://hyprland.org/).
- Phone Hub is a fork of [KDE Connect](https://kdeconnect.kde.org/).

## Licence

This repository (shell, configuration, installer) is licensed under the GNU General Public License,
version 3 (see [LICENSE](LICENSE)). The File Manager is Apache-2.0 and Phone Hub is GPL-3.0; each
lives in its own repository with its own licence file.
