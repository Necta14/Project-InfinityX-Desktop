-- Material 3 Expressive window look for the InfinityX shell:
-- M3 "large" corners, light blur and a soft tonal shadow instead of heavy elevation.
-- Loaded from custom/general.lua with
--   require("custom.m3e-visual")
-- (remove that line to go back to the upstream look).
hl.config({
    decoration = {
        rounding = 16,
        rounding_power = 2,
        blur = {
            size = 6,
            passes = 2,
        },
        shadow = {
            range = 8,
            render_power = 3,
            color = "rgba(00000018)",
        },
    },
})
