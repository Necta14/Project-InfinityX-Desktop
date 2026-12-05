# Edge light

A light that runs around the screen edge when a notification arrives, like the notification light of the phone. It is off by default.

![The Edge light page](../images/settings-edge-light.png)

## Turning it on

**Settings > Infinity Suite > Misc > Edge light** (also linked from Settings > Notifications). Switch **Enable** on. The panel is only loaded while `edgeLight.enable` is `true`, so it costs nothing when off.

## Options

| Option | Values | Default | Key |
|---|---|---|---|
| Enable | on, off | off | `edgeLight.enable` |
| Pulse count | 1 to 5 | 3 | `edgeLight.pulseCount` |
| Stroke width (px) | 2 to 32 | 8 | `edgeLight.strokeWidth` |
| Corner radius (px) | frame style only | 22 | `edgeLight.cornerRadius` |
| Render style | `default` (bars on the left and right edges) or `rounded` (a frame on all sides) | `default` | `edgeLight.style` |
| Animation effect | `none` (Standard), `breathing`, `wave`, `sparkle`, `chase`, `comet` | `none` | `edgeLight.effect` |
| Color mode | `accent`, `notification`, `wallpaper`, `rainbow`, `custom` | `accent` | `edgeLight.colorMode` |
| Custom color | a hex colour such as `#ff4081`, used in `custom` mode | `#ffffff` | `edgeLight.customColor` |
| Stay dark in Do Not Disturb | | on | `edgeLight.skipWhenSilent` |
| Only while the screen is locked | | off | `edgeLight.onlyWhenLocked` |
| Also over fullscreen windows | | on | `edgeLight.overFullscreen` |

The page opens with a preview of the screen.

## Trigger it by hand

```
qs -c infinityx ipc call edgeLight trigger
```

Plays the light once with the current settings. It needs the feature to be enabled, because the panel is not loaded otherwise.

## Notes

- With **Also over fullscreen windows** off, the light does not play over a fullscreen window.
- No external tools are needed. No administrator rights.
