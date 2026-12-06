# Installing Project InfinityX Desktop

> **Status: the installer is new. It has been run on CachyOS and on a clean Arch Linux install; other setups are untested.**
> It was exercised with `--dry-run`, with `--check` against faked systems (Plasma, GNOME,
> existing Hyprland configs, TTY-only, Manjaro, Artix without systemd, a non-Arch distribution)
> and with real runs into a throw-away test home (`--prefix-home`), including backups, the
> side-by-side profile and uninstall. The package step, the Python venv step, the font download,
> the session start and every optional stage have not been run end to end on a fresh system. Read
> the `--check` report and the dry-run output before you run it for real, and keep your own
> backup of `~/.config` for the first install. `docs/testing.md` is the checklist for a first tester.

## Contents

1. [Supported distributions and what "tested" means](#1-supported-distributions-and-what-tested-means)
2. [Before you start](#2-before-you-start)
3. [Quick path](#3-quick-path)
4. [The installer, stage by stage](#4-the-installer-stage-by-stage)
5. [Installer options](#5-installer-options)
6. [Manual installation](#6-manual-installation)
7. [Packages: what each is for and what breaks without it](#7-packages)
8. [First start](#8-first-start)
9. [Updating](#9-updating)
10. [Uninstalling and restoring](#10-uninstalling-and-restoring)
11. [Known limitations](#11-known-limitations)
12. [Troubleshooting](#12-troubleshooting)
13. [How the installer adapts to your system](#13-how-the-installer-adapts-to-your-system)
14. [Profile mode (side-by-side) and its limits](#14-profile-mode-side-by-side-and-its-limits)
15. [Short walkthroughs: from KDE Plasma, GNOME, or another Hyprland config](#15-short-walkthroughs)

---

## 1. Supported distributions and what "tested" means

| Distribution | Status |
|---|---|
| CachyOS | **Tested.** The desktop is developed and used daily on it. |
| Arch Linux | **Tested.** The installer was run on a clean Arch Linux install (a virtual machine) and the desktop starts and works there. |
| EndeavourOS, Manjaro and other Arch-based systems with `pacman` | **Untested.** They should work; package names and versions may differ. |
| Debian, Ubuntu, Fedora, openSUSE, NixOS, ... | **Not supported.** The installer refuses politely and changes nothing. `--config-only` copies only the configuration files (no packages); you would have to provide every dependency yourself (section 7 lists them). |

"Tested" means: a person installed and ran the desktop on that distribution. Only CachyOS and
plain Arch Linux count so far, and each on one machine: hardware, an existing desktop or an
existing Hyprland configuration can still behave differently on yours.

Requirements: **Hyprland 0.57 or newer** (the configuration is Lua, `hl.*` API, which older
versions do not read), a user account with `sudo`, and the `quickshell-git` AUR package.
An AUR helper (`yay` or `paru`) is needed for the AUR packages; the installer never installs a
helper for you.

## 2. Before you start

**Back up first.** The installer makes timestamped backups of everything it replaces, but a
copy of your own is cheap insurance:

```
cp -a ~/.config ~/config-backup-before-infinityx
```

### Exactly what will be touched

In your home directory:

| Path | What happens |
|---|---|
| `~/.config/hypr` | Untouched in profile mode (section 14). Otherwise: if it exists and was not installed by this installer, the **whole folder (or symlink) is moved** to the backup folder, then the new config is copied in. On later runs, changed files are backed up one by one. Files you own are never overwritten: `custom/*`, `hyprland/colors.lua`, `hyprlock/colors.conf`, `hyprland/shellOverrides/main.lua`. |
| `~/.config/matugen` | `config.toml` and `templates/` are copied (existing files backed up). |
| `~/.config/kitty` | `kitty.conf`, `search.py`, `scroll_mark.py`, `themes/catppuccin-mocha.conf` (existing files backed up); `infinityx-opacity.conf` only if absent. |
| `~/.config/fuzzel` | `fuzzel.ini` (backed up); `fuzzel_theme.ini` only if absent. |
| `~/.config/uwsm/env` | Session environment (cursor, Qt platform theme). Backed up if present. |
| `~/.config/quickshell/infinityx` | The shell. An existing folder is moved to the backup folder. |
| `~/.local/state/quickshell/.venv` | Python virtual environment (created by `uv`). |
| `~/.local/state/quickshell/user/generated/` | Empty folder the colour pipeline writes into. |
| `~/.local/share/fonts/google-sans-flex/GoogleSansFlex.ttf` | Downloaded font (only after you agree). |
| `~/.local/state/infinityx-desktop/` | The manifest (`manifest`), the backups (`backups/<timestamp>-<pid>/`), and after an uninstall `uninstall-leftovers-*`. |
| `~/.config/hypr/custom/general.lua`, `.../keybinds.lua` | Marked blocks (`-- BEGIN infinityx-installer: ...`) are added when you choose extra keyboard layouts or the laptop extras. |

Optional stages (off by default): `~/.config/fastfetch`, `~/.config/hypr/custom/laptop.lua` and
`custom/scripts/lid.sh`, the `ydotool.service` user service, and the Plymouth boot theme in
`/usr/share/plymouth/themes/infinityx` (system files, initramfs).

System level: only the package stage and the Plymouth stage use `sudo`, and every command is
printed before it runs.

At run time the shell later writes more files (colour files `~/.config/gtk-3.0/gtk.css`,
`~/.config/gtk-4.0/gtk.css`, KDE colour schemes, `~/.config/infinityx/config.json`,
`gsettings` values). Those are not recorded by the installer and are not removed by `uninstall.sh`.

## 3. Quick path

```
git clone <repository-url> infinityx-desktop
cd infinityx-desktop
./install.sh --check
./install.sh --dry-run
./install.sh
```

`--check` detects what you run now (distribution, desktop, display manager, an existing Hyprland
setup, GPU, audio, network, ...), prints what the installer will do about each finding, and changes
nothing (section 13). The same report is printed at the start of every normal run.

`--dry-run` prints every action and changes nothing. Read it, then run without it. The
installer asks before each stage; press Enter to accept the default shown in brackets.
If `shell/` contains only its README, the installer stops at once with an explanation: use a
release archive that includes the shell.

When it finishes it prints a summary: what was installed, what was skipped, warnings, the
backup folder, the manifest, and how to start the session.

## 4. The installer, stage by stage

| # | Stage | Asks | What it changes |
|---|---|---|---|
| 0 | Preflight and detection | nothing | Refuses to run as root. Checks the checkout is complete and that `shell/` is not empty. Reads an existing manifest. Detects the system and prints the report (section 13). With an existing Hyprland config asks a/b/c (section 13). |
| 1 | Distribution check | nothing | Refuses a non-Arch system or one without `pacman` (nothing changed; `--config-only` overrides). Warns if the system is neither CachyOS nor Arch Linux (untested). |
| 2 | Packages | one question per group (see below) | Runs `sudo pacman -S --needed ...` for repository packages and your AUR helper (`yay`/`paru`) for AUR packages. The exact command is printed first. Names unavailable in the repositories and not listed as AUR are reported and skipped. If no helper exists, the AUR packages are listed and skipped (**quickshell-git is an AUR package; without it the shell cannot start**). |
| 3 | Python venv | "Create the venv ...?" | `uv venv --python 3.12 ~/.local/state/quickshell/.venv` and `uv pip install -r packages/python-requirements.txt`. If the whole list fails (usually `pygobject` without its build packages) it retries one package at a time and reports failures. |
| 4 | Fonts | "Download Google Sans Flex now?" | Downloads one `.ttf` over HTTPS from the Google Fonts repository (a second address is tried if the first one fails) into `~/.local/share/fonts/google-sans-flex/` and runs `fc-cache`. The font is licensed under the SIL Open Font License 1.1 (OFL). The file header is checked to be a font. No checksum is pinned (see limitations). Override the URL with the environment variable `GOOGLE_SANS_FLEX_URL`. |
| 5 | Configuration files | one question per component | Copies the Hyprland config, matugen, kitty, fuzzel, uwsm env. Backs up everything that exists. |
| 6 | The shell | "Install the shell?" | Copies `shell/` to `~/.config/quickshell/infinityx` (existing folder moved to the backup). Adds the menu entries **InfinityX Settings** and **Software Update** to `~/.local/share/applications/` and their icon to `~/.local/share/icons/`. |
| 6b | Session entry (profile mode only) | "Run this command now?" (sudo) | Installs the launcher `~/.local/bin/infinityx-session`, writes the session file to the state folder and offers the one `sudo install` command that puts it in `/usr/share/wayland-sessions`. |
| 7 | Keyboard layouts | layouts, pre-filled with the ones detected on your system | Adds a marked block to `custom/general.lua` (of the installed config) with `kb_layout` and `Super+Space` to switch. |
| 8a | Laptop extras | "Install the laptop extras?" (default **yes on a laptop**, skipped on a desktop PC) | Copies `laptop.lua`, `lid.sh`, adds a block to `custom/keybinds.lua`. See `extras/laptop/README.md`. |
| 8b | fastfetch | default **no** | Copies `fastfetch/` to `~/.config/fastfetch`. |
| 8c | ydotool | default **no** | `systemctl --user enable --now ydotool.service` (needed by the on-screen keyboard; it may also need access to `/dev/uinput`, see troubleshooting). |
| 8d | Plymouth | default **no** | **Changes the initramfs and needs a kernel command line change; needs administrator rights.** Skips with a message if `plymouth/frames/` is absent (the animation frames belong to the Project Infinity X ROM and are only included if their owners allow it). Details in `plymouth/README.md`. |
| 9a | File Manager | "Build and install the File Manager?" (default **yes**; `--no-filemanager` skips) | Downloads the package recipe of [Project-InfinityX-Desktop-FileManager](https://github.com/Necta14/Project-InfinityX-Desktop-FileManager) into `~/.cache/infinityx-desktop/build/`, compiles it with `makepkg` (a few minutes) and installs the pacman package `infinityx-filemanager` (asks for `sudo` through pacman). Offers to install the `base-devel` group if the build tools are missing. Then asks whether folders should open with it (`xdg-mime default`, your `mimeapps.list` is backed up). Your current file manager stays installed. |
| 9b | Phone Hub | "Build and install Phone Hub?" (default **yes**, **no** when KDE Connect is installed; `--no-phonehub` skips) | Same procedure for [Project-InfinityX-Desktop-PhoneHub](https://github.com/Necta14/Project-InfinityX-Desktop-PhoneHub): compiles the KDE Connect fork (10 minutes or more) and installs the package `phonehub`, which replaces the `kdeconnect` package (pacman asks first). The phone needs the Phone Hub app, described in that repository. |
| - | Summary | nothing | Prints results; the manifest is at `~/.local/state/infinityx-desktop/manifest`. |

Package groups in stage 2: first the **required** list (one question for the pacman command
and one for the AUR command), then one question for the **recommended** list, then, in
interactive mode only, one question per **optional** group (video wallpapers, screen
recording, Phone Hub, ...). Nothing optional is ever installed by default or with `--yes`.

Backups: any existing file about to be replaced is first copied (directories and symlinks are
moved) to `~/.local/state/infinityx-desktop/backups/<timestamp>-<pid>/`, keeping its path relative to
your home. Nothing is ever deleted by the installer.

## 5. Installer options

| Option | Meaning |
|---|---|
| `--dry-run` | Print every action, change nothing. |
| `--yes`, `-y` | No prompts: every question takes its default. Optional stages stay off unless you add the matching `--with-*`. |
| `--no-packages` | Skip everything that installs software: pacman/AUR packages, the Python venv and the font download. |
| `--prefix-home DIR` | Install into `DIR` instead of your home (testing). System services and system files are not touched in this mode. |
| `--layouts ro,de` | Extra keyboard layouts without being asked. |
| `--with-laptop`, `--with-fastfetch`, `--with-ydotool`, `--with-plymouth` | Make the answer to that optional stage "yes" by default (you are still asked unless `--yes`). `--with-laptop` also asks the laptop question on a machine without a battery. |
| `--check` | Detect the system and print the report; change nothing. Exit status 0, or 3 on an unsupported system. |
| `--hypr-mode profile\|replace\|abort` | Answer the question about an existing Hyprland config without being asked (section 13). With `--yes` and no option the default is `profile`, the safest. |
| `--config-only` | Do not refuse an unsupported distribution; copy only the configuration files, install no packages. |
| `--no-log` | Do not write the log file (section "Log file" in `docs/testing.md`). |

`uninstall.sh` takes `--dry-run`, `--yes`, `--prefix-home DIR` and `--remove-venv`.

A real run writes a log of everything it printed to `~/.local/state/infinityx-desktop/install-<time>-<pid>.log`
(escape codes removed, your home folder shown as `~`, no environment, no passwords; `sudo` reads the password from the
terminal, not from this output). `--dry-run` and `--check` write nothing.

Paths containing spaces are supported.

## 6. Manual installation

For people who prefer not to run scripts. Run the commands from the repository folder. They
work in bash, zsh and fish.

**6.1 Packages.** Install the lists from section 7. Repository packages:

```
sudo pacman -S --needed hyprland uwsm hypridle hyprlock xdg-desktop-portal xdg-desktop-portal-hyprland qt6-base qt6-declarative qt6-5compat qt6-svg qt6-wayland qt6-multimedia qt6-multimedia-ffmpeg qt6-shadertools qt6-positioning qt6-imageformats qt6-virtualkeyboard kirigami kdeclarative syntax-highlighting matugen uv python python-pillow python-numpy jq curl bash libnotify xdg-utils xdg-user-dirs glib2 wireplumber pipewire pipewire-pulse libpulse networkmanager bluez bluez-utils upower polkit polkit-kde-agent gnome-keyring libsecret wl-clipboard cliphist brightnessctl grim slurp kitty fish ttf-jetbrains-mono-nerd
```

AUR packages (with your helper, here `yay`):

```
yay -S --needed quickshell-git ttf-material-symbols-variable-git
```

Recommended (repository, then AUR):

```
sudo pacman -S --needed adw-gtk-theme noto-fonts noto-fonts-cjk noto-fonts-emoji kcmutils kdialog kde-cli-tools kconfig plasma-systemmonitor pavucontrol-qt xdg-desktop-portal-gtk swappy imagemagick ffmpeg playerctl bc power-profiles-daemon ddcutil fprintd ydotool fuzzel wlogout hyprshot hyprpicker tesseract tesseract-data-eng pacman-contrib udisks2 util-linux pciutils iw iproute2 gobject-introspection cairo pkgconf gnome-desktop-4
yay -S --needed bibata-cursor-theme-bin ttf-readex-pro otf-space-grotesk ttf-rubik-vf ttf-twemoji
```

**6.2 Back up and install the Hyprland config.**

```
mkdir -p ~/infinityx-backup
mv ~/.config/hypr ~/infinityx-backup/hypr
mkdir -p ~/.config/hypr
cp -r hypr/. ~/.config/hypr/
chmod +x ~/.config/hypr/hyprland/scripts/*.sh ~/.config/hypr/hyprland/scripts/ai/*.sh ~/.config/hypr/hyprlock/*.sh ~/.config/hypr/custom/scripts/*.sh
```

(If `~/.config/hypr` does not exist yet, the `mv` fails harmlessly; skip it.)

**6.3 Other configs.** Back up whichever of these exist (`cp -a ~/.config/kitty ~/infinityx-backup/kitty`), then:

```
mkdir -p ~/.config/matugen ~/.config/kitty ~/.config/fuzzel ~/.config/uwsm
cp -r config/matugen/. ~/.config/matugen/
cp -r config/kitty/. ~/.config/kitty/
cp -r config/fuzzel/. ~/.config/fuzzel/
cp config/uwsm/env ~/.config/uwsm/env
chmod +x ~/.config/matugen/templates/kde/kde-material-you-colors-wrapper.sh
mkdir -p ~/.local/state/quickshell/user/generated
```

**6.4 The shell.**

```
mkdir -p ~/.config/quickshell/infinityx
cp -r shell/. ~/.config/quickshell/infinityx/
```

**6.5 Python venv** (the path is what `ILLOGICAL_IMPULSE_VIRTUAL_ENV` in `hypr/hyprland/env.lua` points to):

```
uv venv --python 3.12 ~/.local/state/quickshell/.venv
uv pip install --python ~/.local/state/quickshell/.venv/bin/python -r packages/python-requirements.txt
```

**6.6 Font.** Google Sans Flex (OFL):

```
mkdir -p ~/.local/share/fonts/google-sans-flex
curl -fL -o ~/.local/share/fonts/google-sans-flex/GoogleSansFlex.ttf "https://github.com/google/fonts/raw/main/ofl/googlesansflex/GoogleSansFlex%5BGRAD%2CROND%2Copsz%2Cslnt%2Cwdth%2Cwght%5D.ttf"
fc-cache -f ~/.local/share/fonts/google-sans-flex
```

If the download fails, get the font from <https://fonts.google.com/specimen/Google+Sans+Flex>.

**6.7 Keyboard layouts (optional).** Append to `~/.config/hypr/custom/general.lua`:

```
hl.config({ input = { kb_layout = "us,ro", kb_options = "grp:win_space_toggle" } })
```

**6.8 Optional pieces.** Laptop extras: copy `extras/laptop/laptop.lua` to `~/.config/hypr/custom/laptop.lua`,
`extras/laptop/lid.sh` to `~/.config/hypr/custom/scripts/lid.sh` (make it executable) and add
`require("custom.laptop")` to `~/.config/hypr/custom/keybinds.lua`. fastfetch: `cp -r fastfetch/. ~/.config/fastfetch/`.
ydotool: `systemctl --user enable --now ydotool.service`. Plymouth: follow `plymouth/README.md`.

## 7. Packages

Every name in these lists was checked (offline) against the package database of the author's
CachyOS machine. CachyOS adds its own repositories, so on plain Arch a few names marked
as repository packages may live in the AUR instead, and AUR names change over time. AUR names
were not looked up online. The installer reports names it cannot find and skips them. The lists live in
`packages/`: `required.txt`, `recommended.txt`, `optional.txt`; `aur.txt` says which names come
from the AUR (marked **AUR** below).

### Required

| Package | Provides | Breaks without it |
|---|---|---|
| `quickshell-git` **AUR** | The shell runtime (`qs`) | Nothing of the desktop UI runs. Must be rebuilt after Qt updates. |
| `hyprland` (0.57+), `uwsm` | Compositor and session manager | No session. |
| `hypridle`, `hyprlock` | Idle actions; fallback lock screen | No automatic lock / sleep. |
| `xdg-desktop-portal`, `xdg-desktop-portal-hyprland` | Screen sharing, file dialogs | Screen sharing and dialogs fail. |
| `qt6-base`, `qt6-declarative`, `qt6-5compat`, `qt6-svg`, `qt6-wayland`, `qt6-multimedia`, `qt6-multimedia-ffmpeg`, `qt6-shadertools`, `qt6-positioning`, `qt6-imageformats`, `qt6-virtualkeyboard` | Qt 6 modules the shell's QML imports | The shell fails to load or loses widgets (errors name the missing module). |
| `kirigami`, `kdeclarative`, `syntax-highlighting` | `org.kde.kirigami`, `org.kde.syntaxhighlighting` | Settings app and AI chat code blocks fail. |
| `matugen` | Colour generation from the wallpaper | No theme colours. |
| `uv`, `python`, `python-pillow`, `python-numpy` | Python venv and scripts | Wallpaper colour scripts fail. |
| `jq`, `curl`, `bash`, `libnotify`, `xdg-utils`, `xdg-user-dirs`, `glib2` | Tools used by 20+ scripts | Many shell actions fail. |
| `wireplumber`, `pipewire`, `pipewire-pulse`, `libpulse` | Audio | No volume control or sound widgets. |
| `networkmanager` | Network panel (`nmcli`) | No Wi-Fi/Ethernet UI. |
| `bluez`, `bluez-utils` | Bluetooth panel | No Bluetooth UI. |
| `upower` | Battery | No battery indicator. |
| `polkit`, `polkit-kde-agent` | Privilege prompts (`pkexec`) | Update and system actions cannot ask for a password. |
| `gnome-keyring`, `libsecret` | Secrets (started by the Hyprland config) | Keyring-using features fail. |
| `wl-clipboard`, `cliphist` | Clipboard and its history | No clipboard history. |
| `brightnessctl` | Backlight fallback | Brightness keys may not work. |
| `grim`, `slurp` | Screenshots, region selection | No screenshots or OCR. |
| `kitty`, `fish` | Terminal and shell used by the shell's built-in actions | "Update", "Change password" and terminal buttons fail (changeable, see limitations). |
| `ttf-jetbrains-mono-nerd`, `ttf-material-symbols-variable-git` **AUR** | Monospace font and the icon font | Icons show as empty squares. |

### Recommended

| Package | For | Breaks without it |
|---|---|---|
| `adw-gtk-theme` | GTK theming from wallpaper colours | GTK apps are not themed. |
| `bibata-cursor-theme-bin` **AUR** | The cursor theme (`Bibata-Modern-Classic`) | Default cursor. |
| `ttf-readex-pro`, `otf-space-grotesk`, `ttf-rubik-vf` **AUR** | Remaining shell fonts | Fallback fonts, slightly different look. |
| `noto-fonts`, `noto-fonts-cjk`, `noto-fonts-emoji`, `ttf-twemoji` (**AUR**) | Text and emoji coverage | Missing glyphs. |
| `kcmutils`, `kde-cli-tools`, `kconfig`, `kdialog` | Settings pages that open KDE modules; file dialogs | Those buttons do nothing. |
| `plasma-systemmonitor`, `pavucontrol-qt` | Task manager and volume mixer buttons | Buttons do nothing. |
| `xdg-desktop-portal-gtk` | GTK file dialogs | Some apps lack dialogs. |
| `swappy` | Annotating a screen snip | Edit action unavailable. |
| `imagemagick`, `ffmpeg` | Screenshots crop, thumbnails, video wallpaper thumbs | Wallpaper picker and snips degrade. |
| `playerctl`, `bc` | Media keys, MPRIS | Media binds fail. |
| `power-profiles-daemon`, `ddcutil`, `fprintd` | Power profiles, external monitor brightness, fingerprint | Those toggles are missing. |
| `ydotool` | On-screen keyboard (plus the installer's ydotool stage) | No on-screen keyboard. |
| `fuzzel`, `wlogout` | Fallback launcher and session menu when the shell is not running | No fallback. |
| `hyprshot`, `hyprpicker`, `tesseract`, `tesseract-data-eng` | Fallback screenshot, colour picker, OCR | Those binds fail. |
| `pacman-contrib`, `udisks2`, `util-linux`, `pciutils`, `iw`, `iproute2` | Settings pages for apps, storage, network, system | Those pages are partly empty. |
| `gobject-introspection`, `cairo`, `pkgconf`, `gnome-desktop-4` | Build requirements of `pygobject` in the venv (thumbnails) | `pygobject` fails to build; thumbnails do not work. |

### Optional (one feature each; never installed by default)

| Package | Feature |
|---|---|
| `mpvpaper` (**AUR** or repo) | Video wallpapers |
| `wf-recorder` | Screen recording |
| `translate-shell` | Screen translate |
| `songrec` | Music recognition |
| `cava`, `libcava` (**AUR**) | Audio visualiser |
| `easyeffects` | Audio effects page |
| `geoclue` | Location for the weather widget |
| `nwg-displays` | Display layout editor (writes `monitors.lua`) |
| `ollama` | Local AI helper scripts |
| `scrcpy`, `android-tools`, `phonehub` (**AUR**) | Phone Hub |
| `cloudflare-warp-bin` (**AUR**) | WARP toggle |
| `flatpak`, `waydroid` | Apps inventory sources |
| `7zip`, `yt-dlp`, `libqalculate`, `psmisc`, `procps-ng`, `fastfetch` | Single features |
| `plymouth` | Boot theme (see `plymouth/README.md`) |

Fan control is not shipped; the shell shows "service is not running" for that tile.

Python packages (`packages/python-requirements.txt`): `materialyoucolor`, `pillow`, `numpy`,
`opencv-python-headless`, `click`, `tqdm`, `loguru`, `pygobject`, `kde-material-you-colors`.
Left out on purpose: `rembg[cpu]` (lock-screen depth effect) and `evdev` (Phone Hub display).

## 8. First start

1. **Log out** of your current session.
2. In your display manager's session list choose **Hyprland (uwsm-managed)** (or **Project InfinityX** if you chose the
   side-by-side profile, section 14) (the file
   `hyprland-uwsm.desktop`). From a text console you can run `uwsm start hyprland.desktop`.
   A plain "Hyprland" entry also starts, but `~/.config/uwsm/env` (cursor theme, Qt platform theme) is only read by uwsm sessions.
3. Log in. The shell starts from the Hyprland config (`qs -c infinityx`). The first start
   uses neutral dark colours.
4. **Set a wallpaper**: press `Super+Ctrl+T` to open the wallpaper selector. Picking a
   wallpaper runs the colour pipeline: matugen writes new colours for the shell, the
   Hyprland borders, the lock screen, GTK, fuzzel and the terminal.
5. Open **Settings** with `Super+I`. `Shift+Super+Alt+/` opens the welcome app and
   `Super+/` the keybind cheat sheet. `Super` alone opens the start menu.
6. If the shell is blank or crashed: `Ctrl+Super+R` restarts it.
7. If you added keyboard layouts, `Super+Space` switches.

## 9. Updating

```
cd infinityx-desktop
git pull
./install.sh --dry-run
./install.sh
```

The installer is idempotent. Files that did not change are left alone; files that changed
upstream are replaced after a backup; files you own (`custom/*` and the generated colour
files) are kept; block edits are rewritten in place. After a Qt update, rebuild the shell
runtime (`yay -S quickshell-git`), because it is linked against Qt.

## 10. Uninstalling and restoring

```
./uninstall.sh --dry-run
./uninstall.sh
```

It reads `~/.local/state/infinityx-desktop/manifest` and:

- removes only files that are still **exactly** what the installer placed (checked by hash);
- moves anything you or matugen changed to `~/.local/state/infinityx-desktop/uninstall-leftovers-*/`
  instead of deleting it;
- restores the original files and folders the installer backed up (for example your old `~/.config/hypr`);
  if a path still holds files that are not from the installer, it tells you and leaves your backup where it is;
- in profile mode: puts your own `~/.config/hypr` back first if a session switch was left active (it refuses while a
  Project InfinityX session is running), removes the profile folder and the launcher, and prints the `sudo rm` command for the
  session entry in `/usr/share/wayland-sessions` (it asks before running it; with `--yes` it only prints it);
- offers to disable the `ydotool` user service if the installer enabled it;
- keeps the Python venv unless you pass `--remove-venv`;
- does not remove installed packages and does **not** revert system changes (Plymouth, initramfs); it prints what to undo.

## 11. Known limitations

- **Young installer.** See the box at the top. Only CachyOS and plain Arch Linux count as tested, on one machine each.
- **Screenshots can be uploaded to a third party.** The "Google Lens" action (`Super+Shift+A`) crops the
  region you select, **uploads the image to the public file host `uguu.se`** and opens the resulting link in
  Google Lens. This happens in the shell's own region selector and in the fallback script
  `hypr/hyprland/scripts/snip_to_search.sh` (used when the shell is not running), which does this exactly:
  `grim -g "$(slurp)" /tmp/image.png`, then `curl -sF files[]=@/tmp/image.png https://uguu.se/upload`, then
  `xdg-open https://lens.google.com/uploadbyurl?url=<link>`, then it deletes the temporary file. Do not use it for anything private.
  Other features also use the network when you trigger them (random-wallpaper downloads, AI chat, weather, WARP); this guide does not audit them.
- **Google Sans Flex download is not checksum-pinned** and the exact file name in the Google Fonts repository
  was not re-verified offline. If the download fails, install the font by hand.
- **Terminal and shell are hard-wired to `kitty` and `fish`** in the shell's default actions. Change them in
  `~/.config/infinityx/config.json` (created by the shell on first run) under `apps`: `terminal`, `update`,
  `changePassword`, `taskManager`, `volumeMixer`, plus the KDE settings entries. The Hyprland launchers (`Super+Return` etc.)
  use the first available program from the lists in `~/.config/hypr/hyprland/variables.lua`; override them in `~/.config/hypr/custom/variables.lua`.
- **Settings pages use KDE modules** (`kcmshell6 ...`) and need `kcmutils` plus the KDE modules installed.
- **`quickshell-git` must be rebuilt** after Qt major updates.
- **Monitors:** the default is "preferred mode, auto position, scale 1". Use `nwg-displays` (optional) or
  `~/.config/hypr/monitors.lua` (see `docs/hyprland.md`) for layouts.
- **Phone Hub, fan control, EasyEffects, WARP, Waydroid** are optional features; none is installed by default and fan control is not shipped.
- **Plymouth frames are not included** (see `plymouth/README.md`).
- **Qt theming** uses `QT_QPA_PLATFORMTHEME=kde` (set in `hypr/hyprland/env.lua` and `config/uwsm/env`).

## 12. Troubleshooting

**The installer says `shell/` is empty.** You cloned the source tree without the release build. Use a release
archive, or copy the shell sources into `shell/`. Nothing was changed.

**"no AUR helper found".** Install `yay` or `paru` yourself (needs `base-devel` and `git`), then either re-run the installer
or run the `yay -S --needed ...` command from section 6.1. Without `quickshell-git` the shell cannot start.

**A package "not found in the repositories".** The name differs on your distribution or has moved to the AUR.
Search with `pacman -Ss <name>` or `yay -Ss <name>` and install the right one; the installer continues without it.

**`pygobject` fails to build in the venv.** Install `gobject-introspection cairo pkgconf gnome-desktop-4` (and
`base-devel`), then `uv pip install --python ~/.local/state/quickshell/.venv/bin/python pygobject`. Only thumbnail generation needs it.

**`uv venv --python 3.12` fails.** `uv` downloads CPython when it is missing, which needs network access. Offline, install a
system `python3.12` or edit the version in `install.sh`.

**The font download fails or is rejected.** Download the `.ttf` from Google Fonts and place it in
`~/.local/share/fonts/google-sans-flex/`, then run `fc-cache -f`.

**Black screen or no shell after login.** From a TTY run `qs -c infinityx` and read the error. Typical causes: a missing Qt module
(install the Qt packages from the required list), `quickshell-git` built against an older Qt (rebuild it), or an empty
`~/.config/quickshell/infinityx`. Hyprland reports Lua errors in a bar at the top of the screen; check the file it names under `~/.config/hypr`.

**Hyprland shows a config error mentioning `hl`.** Your Hyprland is older than 0.57. Update it.

**There is no "Hyprland (uwsm-managed)" session.** Start from a TTY with `uwsm start hyprland.desktop`, or check that the
`hyprland` package installed `/usr/share/wayland-sessions/hyprland-uwsm.desktop`.

**Cursor looks wrong.** Install `bibata-cursor-theme-bin` and log in again; `config/uwsm/env` and `hypr/hyprland/execs.lua` both use `Bibata-Modern-Classic`.

**Colours never change.** Run `matugen --version`; make sure `~/.config/matugen/config.toml` exists and that you picked a wallpaper with
`Super+Ctrl+T`. Run `~/.config/quickshell/infinityx/scripts/colors/switchwall.sh` from a terminal to see errors.

**Lock screen shows no wallpaper after install.** Normal until the first wallpaper is applied (the lock screen colours are regenerated then).

**On-screen keyboard does nothing.** Enable `ydotool.service` (installer stage 8c) and make sure your user may write to `/dev/uinput`
(for example through the `input` group or a udev rule, depending on your distribution).

**"Open with" menus in KDE applications are empty.** `hypr/hyprland/env.lua` sets `XDG_MENU_PREFIX=plasma-`, which expects the
`plasma-applications.menu` file from `plasma-workspace`. Install it, or remove that line.

**I want my old config back.** Run `./uninstall.sh`, or copy the files by hand from
`~/.local/state/infinityx-desktop/backups/<timestamp>-<pid>/` (paths there mirror your home directory).

## 13. How the installer adapts to your system

**Coexistence, never replacement.** The installer adds a Hyprland session next to the desktop you use now.
It never removes or reconfigures KDE Plasma, GNOME or any other desktop, never changes your display manager or your
default session, and never touches their configuration folders. This sentence is printed at the start of every report.

Run `./install.sh --check` to see the detection without changing anything. Every detection reads only (files under
`/etc`, `/usr/share`, `/sys`, your home, `pacman -Qq`, `localectl status`); nothing is created or started.

### What is detected, and what the installer does about it

| Finding | How it is read | What the installer does |
|---|---|---|
| Distribution, family | `/etc/os-release` (`ID`, `ID_LIKE`); `pacman` present | Arch family with pacman: continues (CachyOS and Arch Linux tested, others untested). Anything else: refuses, changes nothing, exit status 1 (`--check`: 3). Manjaro, EndeavourOS, Garuda, Artix, ... count as Arch family. |
| Init system | `/run/systemd/system`, OpenRC/runit/s6/dinit folders | Not systemd (Artix, ...): `uwsm` is skipped, the ydotool user-service step is skipped, the session is started with `start-hyprland`/`Hyprland`, nothing is enabled for you; services (NetworkManager, bluetooth, upower, power-profiles-daemon) must be enabled with your init system. |
| Desktops installed / running | `XDG_CURRENT_DESKTOP`, `XDG_SESSION_DESKTOP`, `DESKTOP_SESSION`, `XDG_SESSION_TYPE`, session files in `/usr/share/wayland-sessions` and `xsessions`, package names (KDE Plasma, GNOME, Hyprland, Sway, niri, COSMIC, Xfce, Cinnamon, others) | Informational: nothing of them is touched. Plasma and GNOME get the rules below. No desktop and a text console: the report prints the command to start the session. |
| Display manager | symlink of `/etc/systemd/system/display-manager.service` (SDDM, GDM, LightDM, greetd, ly, none); enabled service on other init systems | Never changed. The summary says exactly how to pick the session there (section 8). No display manager: it prints the command. |
| Existing Hyprland config | `~/.config/hypr` present? a symlink? the project's marker file `.infinityx-desktop`; fingerprints of upstream end-4/illogical-impulse (`~/.config/illogical-impulse`, `~/.config/quickshell/ii`, or the `hyprland/` + `custom/` layout), HyDE (`~/.config/hyde`, `~/.local/share/hyde`), ML4W (`~/.config/ml4w`, `~/.mydotfiles`), Omarchy (`~/.local/share/omarchy`, `~/.config/omarchy`), JaKooLit (`hypr/UserConfigs`), Caelestia (`~/.config/caelestia`, `~/.config/quickshell/caelestia`); a small config without sub-folders = hand-written; anything else = "another configuration" | See "Existing Hyprland config" below. |
| Other bars and shells | uncommented `exec`/`exec-once`/`hl.exec_cmd` lines in the existing config (waybar, ags, eww, swaync, dunst, mako, hyprpanel, nwg-panel, `qs -c <other>`) and enabled user services | Reported only. The new config does not start them, so in the new session the shell replaces your bar and notification daemon. Your old config is not changed and keeps working in your own session. |
| AUR helper | `yay`, `paru` | None: the AUR packages are listed with the exact commands (`yay-bin` build steps, then `yay -S --needed ...`); repository packages continue. `quickshell-git` is an AUR package; the shell cannot start without it. |
| GPU | `/sys/class/drm/card*/device/vendor` (Intel, AMD, NVIDIA) | NVIDIA: notes only (modeset state, early-KMS modules, `LIBVA_DRIVER_NAME`, `__GLX_VENDOR_LIBRARY_NAME`, `NVD_BACKEND`, `AQ_DRM_DEVICES` on hybrid laptops). No kernel parameter, module or driver is changed. |
| Laptop or desktop | a battery in `/sys/class/power_supply` (batteries of mice and headsets are ignored) | Laptop: the laptop extras are offered, default yes. Desktop PC: that question is skipped (`--with-laptop` brings it back). |
| HiDPI hint | preferred mode of a connected output, 2560 pixels wide or more | A hint only; "unknown" when not readable. The default scale stays 1; set it in `monitors.lua`. |
| Login shell, terminals | `getent passwd`, installed terminal emulators | Informational. Your login shell is never changed. |
| Polkit agent | `polkit-kde-agent`, `polkit-gnome`, `hyprpolkitagent`, `lxqt-policykit`, ... | One found: reused, no second agent is added (only one can register). None, and not KDE: `hyprpolkitagent` (or `polkit-gnome` when the first is not in your repositories) replaces `polkit-kde-agent` in the install list. |
| Portals | `xdg-desktop-portal-hyprland/-kde/-gtk/-gnome` | Outside KDE, `xdg-desktop-portal-gtk` is added next to `-hyprland`. |
| Audio | `pulseaudio` vs `pipewire` + `pipewire-pulse` + `wireplumber` | PulseAudio: the PipeWire packages are skipped by default (replacing it also changes your other sessions); you are asked, default no. The shell's volume widgets need PipeWire. |
| Network | enabled services: NetworkManager, iwd, systemd-networkd, connman | Not NetworkManager: warning that the Network settings pages (Wi-Fi, Ethernet through `nmcli`) will not work; NetworkManager is not installed next to your active manager; everything else continues. NetworkManager installed but not enabled: warning, the installer does not enable it. |
| Bluetooth | `bluez` installed and its service enabled | Warns when the service is not enabled. |
| Keyring | `gnome-keyring`, KDE Wallet (`kwallet-pam`, `kwalletmanager`) | KDE Wallet and no gnome-keyring: **not** installed silently; you are asked (default no) because two services for the secret service can lose or duplicate passwords. The Hyprland config starts `gnome-keyring-daemon`; if both are installed the daemon that starts first wins. |
| Keyboard layouts | `~/.config/kxkbrc` (Plasma), `gsettings` (GNOME), `localectl status` "X11 Layout", `/etc/X11/xorg.conf.d/00-keyboard.conf` | The layout question is pre-filled; variants (`ro+std`) are not carried over. With `--yes` the detected list is used. |

### Coming from KDE Plasma

Reused: `polkit-kde-agent`, `xdg-desktop-portal-kde`, the KDE modules behind the shell's "open system settings" buttons
(`kcmutils`, `kde-cli-tools`); packages that are already installed are skipped by `pacman --needed`. KDE Wallet stays
your keyring (see above). Qt and KDE applications use the shell's generated colours **only inside the Hyprland session**
(`QT_QPA_PLATFORMTHEME=kde` is set by the Hyprland config); your Plasma session keeps its own theme.

### Coming from GNOME

GNOME does not provide a polkit agent or the GTK portal to other sessions, so the installer adds a polkit agent
(`hyprpolkitagent`, or `polkit-gnome`) and `xdg-desktop-portal-gtk` next to `xdg-desktop-portal-hyprland`. GDM lists
sessions from `/usr/share/wayland-sessions` (the default): after installing, click your user name, then the gear icon
at the bottom right, and choose the new session. GNOME keeps its keyring and theme.

### Existing Hyprland config: three choices

When `~/.config/hypr` exists and is not from this project, the installer asks once (the default is the safest):

| | Choice | What happens |
|---|---|---|
| a | **Side-by-side profile** (default) | The config is installed to `~/.config/hypr-infinityx` and a second session "Project InfinityX" is added. Your `~/.config/hypr` is not modified. Section 14 explains how and its limits. |
| b | Replace with backup | Your `~/.config/hypr` (a folder or a symlink) is moved to the backup folder and the new config is installed there. This is what the installer did before. A dotfiles set with its own update tool (HyDE, ML4W, ...) may recreate the folder. |
| c | Abort | Nothing is changed. |

A config that already comes from this project is updated in place (changed files are backed up, `custom/` and the
generated colour files are kept). A symlink to `~/.config/hypr-infinityx` means a session switch is active (or did not
restore): the installer stops and tells you to run `infinityx-session --restore`.

Option `--hypr-mode profile|replace|abort` answers the question; with `--yes` and no option the answer is `a`.

### Where things are recorded

Every decision is written to the manifest (`decision` lines: Hyprland mode, config folder, what was detected, layouts;
`sysfile` for the session entry installed with sudo). `uninstall.sh` prints them and undoes exactly them.

## 14. Profile mode (side-by-side) and its limits

**How Hyprland selects its configuration.** Hyprland reads `$XDG_CONFIG_HOME/hypr/hyprland.lua` (or `.conf`), and
`Hyprland --config <file>` (`-c`) can name another main file. uwsm sessions are defined by a `.desktop` file and
`uwsm start -N <name> -D Hyprland -- <compositor command line>` (or an entry id such as `hyprland.desktop`).

**Why `--config` alone is not enough.** The configuration tree and the shell refer to `~/.config/hypr/...` by absolute
path in many places: `hyprland.lua` tests `~/.config/hypr/custom/*.lua` before loading them (7 places), `execs.lua`,
`keybinds.lua`, `variables.lua` (all launcher chains), `hyprlock.conf`, `custom/` stubs, the laptop extras, the
matugen templates (`output_path = '~/.config/hypr/hyprland/colors.lua'`, `.../hyprlock/colors.conf`) and the shell, which
writes `hyprland/shellOverrides/main.lua` and the generated colours into that folder (about 30 references in this
repository, more in the shell). Pointing Hyprland at another folder would make half of these read your own config, or write into
it. A fully correct side-by-side mode therefore needs `~/.config/hypr` itself to be the profile while the session runs.

**What the installer does instead: the `infinityx-session` launcher** (`~/.local/bin/infinityx-session`, a plain script
you can read). The "Project InfinityX" session entry runs it. In order:

1. It refuses to start when another Project InfinityX session is active, and first restores a switch that a crash left behind.
2. It writes `~/.local/state/infinityx-desktop/session-switch` (what was there, before changing anything).
3. A symlink at `~/.config/hypr` is remembered and replaced; a real folder is **renamed** to
   `~/.config/hypr.saved-by-infinityx-<time>` (never deleted, never copied). Then `~/.config/hypr` becomes a symlink to
   `hypr-infinityx`.
4. It reads `~/.config/hypr-infinityx/session-env` (cursor theme, Qt platform theme; your own `~/.config/uwsm/env`
   is not touched), then starts `uwsm start -e -D Hyprland hyprland.desktop` (systemd) or `start-hyprland`/`Hyprland`.
5. When the compositor exits (or the launcher is terminated) it removes the link and renames your folder back.

`infinityx-session --restore` does step 5 by hand; `--status` shows the state.

**The session file.** Login screens list sessions from `/usr/share/wayland-sessions`, a system folder. The installer
writes `infinityx.desktop` (`Name=Project InfinityX`, `Exec=<absolute path of the launcher>`, `DesktopNames=Hyprland`) into
`~/.local/state/infinityx-desktop/` and shows the exact command:

```
sudo install -Dm644 -- ~/.local/state/infinityx-desktop/infinityx.desktop /usr/share/wayland-sessions/infinityx.desktop
```

It asks before running it. With `--yes` it only prints it. Without the entry you can start the session from a text
console with the launcher's path.

**Shared things in profile mode.** `~/.config/matugen`, `kitty`, `fuzzel` and the shell folder
`~/.config/quickshell/infinityx` are shared locations. If a kitty, fuzzel or matugen config exists, the question
defaults to "no" for kitty and fuzzel (matugen's `config.toml` is needed by the colour pipeline and defaults to yes, with a backup). Your
`~/.config/uwsm/env` is never replaced in this mode. The Python venv and `~/.local/state/quickshell/` may belong to
upstream illogical-impulse; the installer asks before touching an existing venv.

**Limits, honestly:**

- **One Hyprland config at a time.** While a Project InfinityX session runs, `~/.config/hypr` is the profile for
  everything that reads it, including a second Hyprland session started on another TTY, and editors. Do not run both
  sessions at the same time.
- **A hard crash, power loss or `kill -9` of the launcher** leaves `~/.config/hypr` switched. The next start of the
  Project InfinityX session restores it first; otherwise run `infinityx-session --restore` before starting your own
  Hyprland session. If your own session starts first, it loads the InfinityX config until you restore.
- **Tools run outside the session** (for example `switchwall.sh` from a terminal in your own session) write to your own
  `~/.config/hypr`. Use the shell inside the Project InfinityX session.
- **Generated colour files** live in `~/.local/state/quickshell/user/generated/` and `~/.config/gtk-*/gtk.css`, which
  are shared; whichever session applies a wallpaper last wins.
- **The launcher path is baked into the session file**, which is system-wide: on a machine with several users it works
  for the user who installed it only.
- The session start line `uwsm start -e -D Hyprland hyprland.desktop` and the way a display manager hands the
  environment to the launcher have not been verified on a real machine (see `docs/testing.md`).

## 15. Short walkthroughs

**From KDE Plasma (SDDM).**
1. `./install.sh --check`: Plasma and SDDM are listed; KDE Wallet and the Plasma polkit agent are reused.
2. `./install.sh`; accept the packages (answer "no" to the extra keyring question unless you want it).
3. Log out of Plasma, at the SDDM session menu pick **Hyprland (uwsm-managed)**.
4. To go back: log out and pick Plasma again. Plasma is untouched.

**From GNOME (GDM).**
1. `./install.sh --check`: GNOME and GDM are listed; a polkit agent and `xdg-desktop-portal-gtk` are added.
2. `./install.sh`.
3. Log out, click your name, then the gear icon at the bottom right of the password screen, pick **Hyprland (uwsm-managed)**.

**From another Hyprland config (hand-written, HyDE, end-4, ...).**
1. `./install.sh --check` names what was found and what is shown for each choice.
2. `./install.sh`, answer `a` (default). The profile is installed to `~/.config/hypr-infinityx`.
3. Run the `sudo install -Dm644 ...` line the installer prints, or accept it when asked.
4. Log out and pick **Project InfinityX** in your login screen. Your own session entry keeps starting your own config.
5. To remove only this: `./uninstall.sh`. Your folder is back where it was.
