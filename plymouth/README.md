# Plymouth boot theme (optional, OFF by default)

> **Warning.** Installing this theme changes the initramfs and needs a change to the kernel
> command line. It needs administrator rights. A mistake here can leave the machine
> showing no boot splash or, in the worst case, failing to boot until you fix the
> initramfs from a rescue shell. Do not install it unless you know how to do that.

## What is here

| File | Purpose |
|---|---|
| `infinityx.plymouth` | Theme description (script module) |
| `infinityx.script` | The animation script: part `a` once, part `b` looped three times, part `c` once, then the last frame stays (30 fps) |

## The frames are NOT included

The animation uses 225 PNG frames (`a-000.png` ... `c-104.png`). They are the boot animation
of the **Project Infinity X ROM** and belong to their owners; they are included in a release
only if the owners allow it. They are deliberately not part of this folder.

If you have the frames and are allowed to use them, put them in `plymouth/frames/`
(files named `a-000.png` to `a-059.png`, `b-000.png` to `b-059.png`, `c-000.png` to `c-104.png`).
Without that folder the installer step prints a clear message and skips itself.

## What the installer stage does (when the frames exist and you confirm)

All commands are shown before they run. Each one uses `sudo`:

```
sudo install -d /usr/share/plymouth/themes/infinityx
sudo cp infinityx.plymouth infinityx.script /usr/share/plymouth/themes/infinityx/
sudo cp frames/*.png /usr/share/plymouth/themes/infinityx/
sudo plymouth-set-default-theme -R infinityx      # selects the theme and rebuilds the initramfs
```

## What you must do yourself

1. Install the `plymouth` package.
2. Make sure `plymouth` is in the `HOOKS` array of `/etc/mkinitcpio.conf` (after `base udev`,
   before `encrypt` / `filesystems`), then `sudo mkinitcpio -P`.
3. Add `quiet splash` to the kernel command line in your bootloader configuration
   (GRUB, systemd-boot, Limine, ... each differs). The installer never edits it.

## Undo

```
sudo plymouth-set-default-theme -R <your previous theme>     # e.g. bgrt, spinner
sudo rm -r /usr/share/plymouth/themes/infinityx
```
and remove `splash` from the kernel command line if you added it. `uninstall.sh` does not revert system changes.
