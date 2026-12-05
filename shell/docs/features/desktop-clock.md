# Desktop clock and widgets

The wallpaper layer can carry a clock, a quote under it and a weather widget. They are drawn by the shell's background panel, below all windows.

![The Background settings page](../images/settings-background.png)

Options: **Settings > Infinity Suite > Desktop clock & widgets** ([page description](../settings/infinity-suite.md#desktop-clock--widgets-background)).

## The clock

| What | Option | Default |
|---|---|---|
| Show the clock | `background.widgets.clock.enable` | `true` |
| Only on the lock screen | `background.widgets.clock.showOnlyWhenLocked` | `false` |
| Style | `background.widgets.clock.style` | `cookie` |
| Placement | `background.widgets.clock.placementStrategy` | `leastBusy` |
| Position (when free) | `background.widgets.clock.x`, `.y` | 100, 100 |

**Styles** (the same list as the lock screen, plus two desktop-only styles): `cookie`, `digital`, `android`, `tallstack`, `thinleft`, `overlap`, `outline`, `datefirst`, `capsules`, `compact`, `seconds`. Choose in **Themes > Desktop clock style** or **Wallpaper & style > Clock**. The picker has Previous and Next buttons and an Apply button.

**Placement.** `free` lets you drag the clock; the position is saved in `x` and `y`. `leastBusy` and `mostBusy` let the shell analyse the wallpaper and put the clock in the calmest or busiest area (with `scripts/images/least_busy_region.py` and `find_regions.py`, which need a Python environment with the image libraries; if they are missing, use `free`).

**Cookie clock.** Analog clock on a rounded cookie shape: number of sides, dial (`dots`, `numbers`, `full`, `none`), hour, minute and second hands, date style (`bubble`, `border`, `rect`, `hide`), hour marks, digits in the middle, and a constantly rotating mode that is expensive on weak GPUs. **Auto styling with Gemini** (`cookie.aiStyling`) asks Gemini to categorise the wallpaper and picks a preset; it needs a Gemini API key and uploads a downscaled copy of the wallpaper, so do not use it with sensitive pictures.

**Digital clock.** Vertical or horizontal, animated digit changes, optional date, adaptive alignment, and a font with family, weight, size, width and roundness. Width and roundness only apply to variable fonts that have these axes, such as Google Sans Flex.

**Extra styles** (`tallstack`, `thinleft`, `overlap`, `outline`, `datefirst`, `capsules`, `compact`, `seconds`) share `background.widgets.clock.custom.color` (`primary`, `secondary`, `tertiary`, `neutral`), `custom.twoTone` and `custom.size`.

## Quote

`background.widgets.clock.quote.enable` (default `false`) and `quote.text` show a line of text under the clock.

## Weather widget

`background.widgets.weather.enable` (default `false`), `placementStrategy` (`free`, default) and `x`, `y`. Weather data comes from `wttr.in` through `curl`. Location, units and refresh interval are under **Misc > Services > Weather** (`bar.weather.*`). Without network access or `curl` the widget stays empty.

## Other options

- `background.hideWhenFullscreen` (`true`): the wallpaper layer is hidden while a window is fullscreen on the workspace.
- Parallax (`background.parallax.*`): the wallpaper shifts with the workspace or the sidebars. See the [reference](../configuration.md#background-background).
- [Animated wallpapers](animated-wallpapers.md).
