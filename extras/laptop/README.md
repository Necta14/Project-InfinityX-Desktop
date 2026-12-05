# Laptop extras (opt-in)

Small additions that only make sense on a laptop. The installer offers them in its
"laptop extras" stage and never enables them by default.

| File | What it does |
|---|---|
| `laptop.lua` | Binds the `XF86NotificationCenter` key (Fn+F9 on many laptops) to the shell's Do Not Disturb toggle, and binds the lid switch to `lid.sh`. |
| `lid.sh` | On AC power, closing the lid sets the backlight to 0 and opening it restores the previous value (outputs stay enabled). On battery it does nothing, so systemd-logind decides. |

## What the installer does

1. Copies `laptop.lua` to `~/.config/hypr/custom/laptop.lua` and `lid.sh` to
   `~/.config/hypr/custom/scripts/lid.sh`.
2. Adds a marked block to `~/.config/hypr/custom/keybinds.lua`:

   ```lua
   -- BEGIN infinityx-installer: laptop extras
   require("custom.laptop")
   -- END infinityx-installer: laptop extras
   ```

To turn the extras off, delete that block (or run `uninstall.sh`).

## Keeping the session alive on AC with the lid closed

`lid.sh` only handles the screen. By default systemd-logind suspends the machine when the
lid closes, even before Hyprland reacts. To keep it running on AC power, tell logind to
ignore the lid there. This is a system setting and the installer does NOT change it:

```
# /etc/systemd/logind.conf.d/lid-on-ac.conf
[Login]
HandleLidSwitchExternalPower=ignore
```

Then apply it with `sudo systemctl kill -s HUP systemd-logind` or simply reboot.

## Requirements

`brightnessctl` (in `packages/required.txt`). The Do Not Disturb bind needs the shell running.
