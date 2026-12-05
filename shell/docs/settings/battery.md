# Battery

**Settings > Battery** shows the charge and links to power options. On a computer without a battery it says "This computer runs on AC power." and hides the battery rows.

![The Battery page](../images/settings-battery.png)

## Contents

- [Requirements](#requirements)
- [Battery (main page)](#battery-main-page)
- [Battery Saver](#battery-saver)
- [Charging](#charging)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| UPower (through Quickshell) and `/sys/class/power_supply` | Charge, state, health, cycle count | Battery rows are hidden. |
| `power-profiles-daemon` | The power profile (Battery Saver page) | The profile choice does nothing. |
| `pkexec` (polkit) | Writing the charge limit | The limit is not applied. |

**Administrator rights:** only **Charging > Apply**. See [Charging](#charging).

## Battery (main page)

| Element | What it does |
|---|---|
| Charge bar | Percentage and state: Charging (with time until full), Plugged in · not charging, Fully charged, About 3 h 20 min left, On battery. |
| Battery Saver | Opens [Battery Saver](#battery-saver). The summary shows the power profile (Power saver, Balanced, Performance). |
| Charging | Opens [Charging](#charging). The summary shows the charge limit. |
| Sleep and idle > Keep awake | Switch. Do not dim the screen, lock or sleep while this is on. State is runtime only. |
| Sleep and idle > Lock screen | Locks the session now. |
| Sleep and idle > Sleep | Suspends the computer now. |
| Battery information | Health (percent, and Wh against Wh when new), Cycle count, Technology, Temperature. Shown when the battery reports them. |

## Battery Saver

| Row | What it does | Default | Key |
|---|---|---|---|
| Power profile: Performance / Balanced / Power saver | Sets the system power profile. | current | none (power-profiles-daemon) |
| Low battery warning (%) | Level of the low warning. | 20 | `battery.low` |
| Critical battery warning (%) | Level of the critical warning. | 5 | `battery.critical` |
| Sleep automatically | Suspends when the battery is almost empty and not charging. | on | `battery.automaticSuspend` |
| Sleep at (%) | Level at which that happens. | 3 | `battery.suspend` |
| Battery full notification (%) | Level that triggers the full notification. 101 turns it off. | 101 | `battery.full` |

The same four level options appear on [Infinity Suite > Misc > General](infinity-suite.md#general).

## Charging

Shown only for laptops that expose a charge limit in `/sys/class/power_supply`. Otherwise: "This computer does not expose charging settings."

| Row | What it does |
|---|---|
| Stop charging at | Upper limit. Keeping the battery below 100 % makes it age more slowly. |
| Start charging below | Lower threshold, where the laptop exposes one. |
| Apply | Opens a confirmation ("Administrator permission is needed."). On confirm, runs `pkexec sh -c ...` to write the values to sysfs. Result banners: "Charge limit applied.", "Nothing was changed: permission was not granted.", "The battery refused this limit." |
| Battery health | Maximum capacity and cycle count. |

The limit is stored by the battery controller. Some laptops forget it after a restart or a firmware update, and then it has to be set again. This page does not make it permanent. No `config.json` key is involved.
