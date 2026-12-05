# Bar indicators

Two optional indicators of the bar, modelled on the Android status bar: the network traffic monitor and the battery bar. Both are off by default. Their options are on **Settings > Infinity Suite > Statusbar** ([Statusbar](../settings/infinity-suite.md#statusbar)).

![The network traffic monitor and the battery bar options](../images/settings-bar-traffic.png)

## Network traffic monitor

Shows the live upload and download speed in the bar.

- **Source.** The shell reads the byte counters of `/proc/net/dev`. It only counts physical links. Loopback, containers, bridges, virtual machines and VPN tunnels are skipped, so a tunnel does not double count its carrier. Nothing is sampled while the monitor is off.
- **No external tools** are needed.

| Option | Values | Default | Key |
|---|---|---|---|
| Show in the bar | on, off | off | `bar.networkTraffic.enable` |
| Display mode | 1 upload only, 2 download only, 3 both | 3 | `bar.networkTraffic.mode` |
| Traffic measurement units | 0 kb/s, 1 Mb/s, 2 kB/s, 3 MB/s, 4 automatic (kB/s or MB/s) | 4 | `bar.networkTraffic.units` |
| Layout | `stacked` (two lines) or `single` | `stacked` | `bar.networkTraffic.layout` |
| Auto hide | hide while there is no activity | off | `bar.networkTraffic.autoHide` |
| Auto hide threshold (kB/s) | below this speed the monitor counts as idle | 0 | `bar.networkTraffic.autoHideThreshold` |
| Hide arrows | | off | `bar.networkTraffic.hideArrows` |
| Refresh interval (s) | seconds between samples | 2 | `bar.networkTraffic.refreshInterval` |

## Battery bar

A thin line along the edge of the bar whose length shows the battery level. It is only useful on a computer with a battery.

| Option | Values | Default | Key |
|---|---|---|---|
| Enable | on, off | off | `bar.batteryBar.enable` |
| Thickness (px) | | 2 | `bar.batteryBar.thickness` |
| Alignment | 0 regular, 1 centre-mirrored, 2 reversed | 0 | `bar.batteryBar.style` |
| Blend colors | blends the empty and full colours with the level | on | `bar.batteryBar.blendColors` |
| Reverse color direction | blends the other way around the colour wheel | off | `bar.batteryBar.blendReverse` |
| Color | `primary`, `secondary`, `tertiary` | `primary` | `bar.batteryBar.color` |
| Low battery color | `error`, `tertiary`, `secondary` | `error` | `bar.batteryBar.lowColor` |
| Charging animation | animates while charging | on | `bar.batteryBar.animate` |
| Custom charging color | use the charging colour below while charging | on | `bar.batteryBar.customChargingColor` |
| Charging color | `primary`, `secondary`, `tertiary` | `tertiary` | `bar.batteryBar.chargingColor` |

Colours are theme roles, so they follow the wallpaper colours and the dark or light mode. The bar also has a battery popup and a resources popup; the warning levels of those meters are `bar.resources.*` in [`config.json`](../configuration.md#bar-bar).
