-- Laptop extras for Project InfinityX Desktop (opt-in).
-- Loaded from ~/.config/hypr/custom/keybinds.lua by a block the installer manages.
-- Remove that block (or this file) to turn the extras off.

-- Fn+F9 style "notification centre" key: toggle Do Not Disturb in the shell.
-- (On many laptops this key sends XF86NotificationCenter. Check yours with `wev`.)
hl.bind("XF86NotificationCenter", hl.dsp.global("quickshell:dndToggle"),
    { description = "Fn: Toggle Do Not Disturb" })

-- Lid switch: see lid.sh. On AC power the screen is only dimmed to zero (outputs stay
-- enabled so external monitors keep working); on battery systemd-logind decides (usually suspend).
local lid = os.getenv("HOME") .. "/.config/hypr/custom/scripts/lid.sh"
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd(lid .. " close"),
    { locked = true, description = "Lid: closed" })
hl.bind("switch:off:Lid Switch", hl.dsp.exec_cmd(lid .. " open"),
    { locked = true, description = "Lid: opened" })
