# Testing Project InfinityX Desktop: checklist for a first tester

Thank you for trying it. The installer has been run against faked systems and throw-away test
homes only; you are the first person to run it on a real machine. Nothing below needs special
knowledge. Keep your own backup of `~/.config` (`cp -a ~/.config ~/config-backup`) before step 3.

What to send back is in section "What to copy back" at the end.

## 0. Before you start

- A machine with an Arch-based distribution (CachyOS and plain Arch Linux are the tested ones; EndeavourOS,
  Manjaro, Garuda, Artix are welcome). A virtual machine is fine for the first run; a real GPU is better for the session itself.
- Know which desktop you use now and how you log in (a login screen, or a text console).
- A second way in, in case the new session does not start: another TTY (Ctrl+Alt+F3) or your old session.

## 1. Look first (changes nothing)

```
git clone <repository-url> infinityx-desktop
cd infinityx-desktop
./install.sh --check > ~/infinityx-check.txt
```

Read `~/infinityx-check.txt`. Check that the facts about your system are right: distribution, desktop
(running and installed), display manager, GPU, laptop or desktop, network manager, audio, keyboard layouts,
whether an existing Hyprland config was recognised and as what. **Note every wrong or missing line**; that is
the most useful result of the whole test.

Then:

```
./install.sh --dry-run
```

It prints every action and changes nothing.

## 2. Pick the run you are doing

| You have | Expect |
|---|---|
| No Hyprland config | The config goes to `~/.config/hypr`; session "Hyprland (uwsm-managed)". |
| A Hyprland config of your own (or HyDE, end-4, ...) | You are asked a/b/c. Choose **a** (side-by-side) the first time. |
| KDE Plasma or GNOME only | Nothing of it is changed; packages already installed are skipped. |

## 3. Install

```
./install.sh
```

- Read what each question says before answering; the default is the safe answer.
- A real run writes a log: `~/.local/state/infinityx-desktop/install-<time>-<pid>.log` (no secrets: escape codes
  are removed, your home folder is shown as `~`, the environment is not recorded; passwords are typed to `sudo`
  on the terminal and never reach the log).
- If you chose the side-by-side profile, the installer prints one `sudo install -Dm644 ...` command and asks whether
  to run it. It installs a single session file into `/usr/share/wayland-sessions`. Without it, the session can
  still be started from a text console with `~/.local/bin/infinityx-session`.
- No AUR helper: the installer lists the AUR packages and the exact commands. `quickshell-git` is one of them; the
  shell cannot start without it.

## 4. After installing, log in and try

1. Log out. In the login screen pick the new session (`Project InfinityX` or `Hyprland (uwsm-managed)`); the installer's
   final summary says how for your display manager.
2. Does a desktop with the shell appear? How long does it take? Is there an error bar at the top of the screen
   (Hyprland shows Lua errors there)?
3. Press `Super+Ctrl+T` to set a wallpaper; the colours should change everywhere.
4. `Super` opens the start menu; `Super+I` the Settings; `Super+Return` a terminal; `Ctrl+Super+R` restarts the shell.
5. In Settings try: Network (needs NetworkManager), Bluetooth, Sound (needs PipeWire), Display, Power.
6. Volume and brightness keys, the lock screen, screenshots, the clipboard history.
7. Open a file dialog from a browser (portals), and use a polkit prompt (for example the Update button).
8. Layouts: if you chose several, does `Super+Space` switch?
9. Profile mode: does your own desktop or Hyprland session still start with your own config afterwards? Run
   `~/.local/bin/infinityx-session --status` (it should say `inactive`) and check that `ls -la ~/.config/hypr`
   shows your own folder again (not a link to `hypr-infinityx`).

Write down what failed, with the exact message.

## 5. If something goes wrong

| Problem | What to do |
|---|---|
| The session returns to the login screen at once | From a TTY: `~/.local/bin/infinityx-session`, read the message. See `~/.local/state/infinityx-desktop/session.log`. |
| After a crash your own Hyprland config looks replaced (profile mode) | `~/.local/bin/infinityx-session --restore`. It puts your folder back (a renamed `~/.config/hypr.saved-by-infinityx-<time>` is the original). |
| Black screen, no shell | From a TTY: `qs -c infinityx` and read the error (usually a missing Qt module or `quickshell-git` built against an older Qt). |
| Anything else | `docs/installation.md`, section 12. |

## 6. Roll back

```
./uninstall.sh --dry-run
./uninstall.sh
```

It removes only what the installer placed (and is still unchanged), moves anything you changed to a "leftovers" folder,
restores the backups (your old `~/.config/hypr` in replace mode), puts `~/.config/hypr` back if a session switch was
left active, and prints the `sudo rm` command for the session file in `/usr/share/wayland-sessions` (it asks first).
Packages stay installed; to remove them use pacman yourself. Your own backup in `~/config-backup` is the last resort.

After the uninstall check: `ls -la ~/.config/hypr` (yours again), `ls /usr/share/wayland-sessions` (the
`infinityx.desktop` entry is gone), and that your usual login works.

## What to copy back

1. The `--check` report: `~/infinityx-check.txt`.
2. The install log: `~/.local/state/infinityx-desktop/install-<time>-<pid>.log` (read it once; it contains the paths
   of your files under `~`, nothing secret).
3. If the session started or failed: `~/.local/state/infinityx-desktop/session.log` (profile mode) and, from a TTY
   after the failure, `journalctl --user -b --no-pager | tail -n 200`.
4. Your answers to these questions:
   - Distribution, desktop, display manager, GPU: were they detected correctly?
   - Which choice did you take (a/b/c, or none)? Did your own desktop still start afterwards?
   - Which Settings pages worked, which were empty or broke?
   - Did the uninstall leave your system exactly as before?

## What this checklist cannot tell yet (please report what you see)

- Whether `uwsm start -e -D Hyprland hyprland.desktop`, started from the launcher by your display manager, gives the
  session its environment (cursor theme, Qt platform theme).
- How each display manager (SDDM, GDM, LightDM, greetd, ly) shows the new session entry.
- Package names on distributions other than CachyOS and Arch Linux, and the AUR package names (they were not looked up online).
- NVIDIA and hybrid-GPU machines: the installer only prints notes.
