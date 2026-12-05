# Notifications

**Settings > Notifications** controls the pop-ups and the Do Not Disturb mode. Notifications themselves are received by the shell's own notification daemon and are listed in the right sidebar.

![The Notifications page](../images/settings-notifications.png)

## Rows

| Row | What it does | Default | Key |
|---|---|---|---|
| Do Not Disturb | Hides pop-ups. Notifications still arrive in the sidebar. | off | none (runtime state of the notification service) |
| Edge light | Opens the [Edge light](infinity-suite.md#edge-light) page. | | |
| Unread count in the bar | Shows the number of unread notifications next to the bell in the bar. | off | `bar.indicators.notifications.showUnreadCount` |
| Show for (ms) unless the app sets its own | How long a pop-up stays. | 7000 | `notifications.timeout` |
| Show on one monitor only | With several monitors, show pop-ups only on the monitor named below. | off | `notifications.monitor.enable` |
| Monitor name | Name of that monitor, for example `eDP-1` (see `hyprctl monitors`). | empty | `notifications.monitor.name` |

Do Not Disturb has other entry points: the quick settings tile, the Sound page and the `dndToggle` global shortcut (see the [tour](../tour.md#on-screen-display)). The pop-ups are also hidden while the right sidebar is open.

## Requirements

None. If another notification daemon is already running, the shell asks whether to stop it (see `conflictKiller.autoKillNotificationDaemons`, default `false`).
