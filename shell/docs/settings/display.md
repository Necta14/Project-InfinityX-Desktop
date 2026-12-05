# Display

**Settings > Display** has the brightness slider, a shortcut to the lock screen, the dark theme, Night Light, anti-flashbang and the list of monitors.

![The Display page](../images/settings-display.png)

## Contents

- [Requirements](#requirements)
- [Display (main page)](#display-main-page)
- [Night Light](#night-light)
- [Dark theme](#dark-theme)
- [Monitor](#monitor)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| `brightnessctl` (laptop panels) or `ddcutil` (external monitors) | Brightness slider | The slider has no effect on that monitor. |
| `hyprsunset` | Night Light | The Night Light switch does nothing. |
| `hyprctl` (Hyprland) | Monitor resolution, refresh rate, scale, orientation | The Monitor page cannot apply changes. |
| `nwg-displays` | Arrange displays | The Arrange displays row is not shown. |

No row asks for administrator rights.

## Display (main page)

| Row | What it does | Default | Key |
|---|---|---|---|
| Brightness level | One slider per controllable monitor. | device | none (hardware) |
| Lock screen | Opens [Lock screen](infinity-suite.md#lock-screen). | | |
| Dark theme | Switch and link. The switch changes the colour mode only, not the wallpaper (`switchwall.sh --mode dark\|light --noswitch`). The row opens the [Dark theme](#dark-theme) page. | on or off, as set | none (colour mode is stored in the generated colours) |
| Night Light | Switch and link. The summary shows On with the schedule. The row opens [Night Light](#night-light). | off | see below |
| Anti-flashbang | Dims the screen when a very bright window appears while the dark theme is on. | off | `light.antiFlashbang.enable` |
| Displays | One row per monitor with its mode, for example `1920 × 1080 at 60 Hz · scale 1`. Opens [Monitor](#monitor). | | |
| Arrange displays | Starts `nwg-displays` to place monitors relative to each other. | | |

## Night Light

**Settings > Display > Night Light.** Tints the screen amber. It uses `hyprsunset`.

| Row | What it does | Default | Key |
|---|---|---|---|
| Use Night Light (main switch) | Turns the tint on or off now. | off | none (runtime state) |
| Schedule | None, or "Turns on at custom time". | custom time | `light.night.automatic` (`true`) |
| Start time | When the schedule turns Night Light on. Shown with a schedule. | 19:00 | `light.night.from` |
| End time | When it turns off. | 06:30 | `light.night.to` |
| Intensity | Colour temperature from 2500 K to 6500 K in steps of 100. Lower is warmer. | 5000 K | `light.night.colorTemperature` |

Turning Night Light on or off by hand lasts until the next scheduled change.

## Dark theme

**Settings > Display > Dark theme.** One main switch, **Use Dark theme**. It regenerates the colours from the wallpaper, so it can take a moment. The same switch exists in the quick settings panel, in the bar's utility buttons and on the Colors page.

## Monitor

**Settings > Display > (a monitor row).** Shows the monitor name and description.

| Row | What it does |
|---|---|
| Resolution | Lists the modes the monitor offers. |
| Refresh rate | Lists the rates for the chosen resolution. |
| Scale | Display scale. |
| Orientation | Landscape, Portrait (90°), Landscape upside down, Portrait (270°). |

Each change runs `hyprctl keyword monitor`. A dialog then asks "Keep these display settings?" and goes back to the previous mode after a countdown if you do not confirm. Changes last until Hyprland restarts. To keep them, put the same `monitor = ...` line in your Hyprland configuration.
