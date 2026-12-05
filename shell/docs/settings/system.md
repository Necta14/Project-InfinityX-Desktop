# System

**Settings > System** has languages, keyboard, date and time, software updates, reset options and two shell actions.

## Contents

- [Requirements](#requirements)
- [System (main page)](#system-main-page)
- [Software updates](#software-updates)
- [Date & time](#date--time)
- [Languages](#languages)
- [Keyboard](#keyboard)
- [Reset options](#reset-options)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| `timedatectl` (systemd) | Date & time | Rows stay on "Loading…". |
| `localectl` | Languages (read-only) | System rows stay empty. |
| `hyprctl` | Keyboard layouts | The layout list is empty. |
| `checkupdates` (pacman-contrib), `yay`, `flatpak`, `pacman-conf` | Software updates | The matching section stays empty. |
| `kitty` | Update and maintenance tasks run in a kitty window | Tasks do not start. |

## System (main page)

| Row | What it does |
|---|---|
| Languages | Opens [Languages](#languages). |
| Keyboard | Opens [Keyboard](#keyboard). |
| Date & time | Opens [Date & time](#date--time). The summary shows the time zone. |
| Software updates | Opens [Software updates](#software-updates). The summary shows "Up to date" or "N updates available". |
| Reset options | Opens [Reset options](#reset-options). |
| Shell > Open the shell config file | Opens [`config.json`](../configuration.md) with `xdg-open`. |
| Shell > Restart the shell | Stops and starts the shell (`qs -c infinityx kill`, then `qs -c infinityx -d`). Open windows stay. |

## Software updates

**Settings > System > Software updates.** Checking needs no privileges. Installing runs in a terminal window (kitty) where `sudo` or your fingerprint can ask for authorisation.

| Element | What it does |
|---|---|
| Banner | "Checking for updates…", "N updates available" or "Your system is up to date", with counts (`x system · y AUR · z Flatpak`) and the time of the last check. **Check again** and **Update**. |
| Update | Runs `yay -Syu; flatpak update` (Flatpak part only when `flatpak` exists). |
| System packages (N) | Lists packages from `checkupdates`. Packages in `IgnorePkg` are marked "held back". **Update system packages only** runs `sudo pacman -Syu`. |
| AUR (N) | Lists packages from `yay -Qua`. **Update AUR packages only** runs `yay -Sua`. |
| Flatpak (N) | Lists updates from `flatpak remote-ls --updates`. **Update Flatpak apps only** runs `flatpak update`. |
| Maintenance > Remove orphan packages | `sudo pacman -Rns` of the orphans. |
| Maintenance > Clean package cache | `sudo paccache -rk2 && sudo paccache -ruk0`. |
| Maintenance > Remove unused Flatpak runtimes | `flatpak uninstall --unused`. |
| Maintenance > Rank mirrors | `sudo cachyos-rate-mirrors`. Works on CachyOS only. |
| Maintenance > Update history | Shows the last 300 install, upgrade and remove entries of `/var/log/pacman.log`. |
| Notifications > Check for updates in the background | Switch. Default `true`. Key `updates.enableCheck`. |
| Notifications > Check every (minutes) | Default `120`. Key `updates.checkInterval`. |

**Administrator rights:** every update and maintenance action except the check and the history. They run `sudo` in the terminal window, not in the shell.

`updates.adviseUpdateThreshold` (75) and `updates.stronglyAdviseUpdateThreshold` (200) set when the shell advises you to update; they are `config.json`-only options.

## Date & time

| Row | What it does | Default | Key |
|---|---|---|---|
| Set time automatically | Keeps the clock in sync with network time servers (`timedatectl set-ntp`). | system | none |
| Time zone | Opens a searchable list (`timedatectl list-timezones`) and sets it (`timedatectl set-timezone`). | system | none |
| Use 24-hour format | Switch between 24-hour and 12-hour clocks. | on | `time.format` (`hh:mm`) |
| Morning and evening marker | am/pm or AM/PM, for 12-hour mode. | | `time.format` (`h:mm ap`, `h:mm AP`) |
| Clock > Second precision | Clocks show seconds accurately. | off | `time.secondPrecision` |

Setting the time zone and automatic time need administrator rights: `timedatectl` asks polkit for authorisation. If it fails a banner says "The change was not applied". The 12/24-hour switch also edits the time variable of `~/.config/hypr/hyprlock.conf` with `sed`.

## Languages

| Row | What it does |
|---|---|
| Interface language > Shell language | Language of the shell's own screens. Auto (System) follows your locale. Stored in `language.ui`. The project is English only; other languages come from files in `translations/`. |
| System > System language, Locale, Date and time format, Numbers and currency, Measurement system | Read-only values from `localectl status`. |

System language and formats are set in `/etc/locale.conf` (`localectl set-locale`, which needs administrator rights). Nothing here changes them.

## Keyboard

| Row | What it does | Default | Key |
|---|---|---|---|
| Layouts | Lists the keyboard layouts of your devices (from `hyprctl -j devices`). Read-only. Set layouts in your Hyprland configuration (`input:kb_layout`). | | none |
| On-screen keyboard > Pin on startup | Keeps the on-screen keyboard docked when the shell starts. Its layout follows the active Hyprland layout. | off | `osk.pinnedOnStartup` |
| Shortcuts > Cheat sheet | Opens [Buttons](infinity-suite.md#buttons) (how keys are drawn). | | |

## Reset options

| Row | What it does |
|---|---|
| Reset Settings style | Puts the greeting, header banner, icon style, motion, name and picture back to the defaults. Other settings stay. Asks first. |
| Reset shell settings | Moves your `config.json` aside as a backup (the dialog tells you the new name and path) so every option returns to its default after a restart. Asks first. |
| Restart the shell | Same as on the main page. |

Only the shell's own settings are reset. Your files, apps and system settings are not touched.
