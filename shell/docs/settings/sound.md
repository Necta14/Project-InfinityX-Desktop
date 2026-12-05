# Sound

**Settings > Sound** shows volume, devices and sound options. Audio goes through PipeWire (or PulseAudio) via Quickshell's audio support.

![The Sound page](../images/settings-sound.png)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| PipeWire with a PulseAudio-compatible server | All sliders and device lists | Lists are empty. |
| `easyeffects` | The Equalizer and effects row | The row is hidden. |

No row asks for administrator rights.

## Rows

| Row | What it does | Default | Key |
|---|---|---|---|
| Media volume | Slider for the default output. The icon mutes. | current | none (audio server) |
| Microphone volume | Slider for the default input. The icon mutes. | current | none |
| Do Not Disturb | Silences notifications. Same switch as on the [Notifications](notifications.md) page. | off | none |
| Media > Output | Choose the output device. | system default | none |
| Media > Input | Choose the input device. | system default | none |
| App volume | One slider per app that is playing sound. | | none |
| Sounds > Battery alert sounds | Plays a sound when the battery is low or full. | off | `sounds.battery` |
| Sounds > Timer (Pomodoro) sounds | Plays a sound when a timer or a Pomodoro phase ends. | off | `sounds.pomodoro` |
| Audio > Equalizer and effects | Opens EasyEffects. | | none |

More audio options live on [Infinity Suite > Misc > General](infinity-suite.md#general): the earbang protection (`audio.protection.*`) limits sudden volume jumps. `sounds.theme` (default `freedesktop`) is a `config.json`-only option.
