# Phone Hub

Phone Hub is the laptop side of a phone integration in the style of Googlebook: notifications, apps in windows, files and device status of your Android phone, on the desktop. This page describes what the **shell** provides. The phone side and the background service are a separate project.

## What belongs to which project

| Part | Where |
|---|---|
| The Phone Hub window (`phonehub.qml`, `modules/phonehub/`, `scripts/phonehub/`) | This shell |
| The Phone Hub daemon (a fork of KDE Connect, run as `phonehub.service`) and the Android app | The separate Phone Hub project |

Without the separate project, the window still opens. It shows "Phone Hub service is not installed" and explains that the package must be built and started with `systemctl --user enable --now phonehub.service`. No phone features work then.

## Requirements

| Needs | For |
|---|---|
| The Phone Hub daemon package (provides the `org.kde.kdeconnect` QML module) and a paired phone on the same network or hotspot | Notifications, files, device list, battery |
| `adb` and `scrcpy` | Apps in windows on the laptop, phone status details, call keys |
| `jq`, `hyprctl` | The launch script that focuses or closes the window |

## Opening it

```
qs -p ~/.config/quickshell/infinityx/phonehub.qml
```

or `scripts/phonehub/toggle.sh`, which opens the window, focuses it when it is on another workspace and closes it when it is focused. The script's header says it is meant for the **F10** key; the shell does not bind keys by itself, so bind the script in your Hyprland configuration. You can also open it from **Settings > Connected devices > Connection preferences > Phone Hub** (the row is hidden when `phonehub.qml` is missing).

While a call rings on the phone, `toggle.sh` answers it instead of opening the window (F10 in the script's comments). `send.sh` (F11 in its comments) sends the files you copied in the file manager to the phone and, while a call rings, declines or hangs up. Both need `adb`.

## Pages

| Page | What it does |
|---|---|
| Home | "Continue from your phone": apps you just used. A "Second screen fluidity" test (about 40 s) that compares the delay on the laptop, over a cable and over Wi-Fi. "About the phone": mobile network, hotspot clients, battery, storage, sound mode, system. Recent notifications. Send to phone. |
| Notifications | The phone's notifications. They also appear in the shell's notification center. You can reply to messages from the laptop. |
| Apps | Search the phone's apps and open one in a window on the laptop (through `scrcpy`). A switch chooses resizable windows (the app follows the window, landscape too) or fixed phone-sized windows. |
| Files | Send files to the phone (drag and drop or a picker), see transfers, browse the phone's storage in the file manager, files received from the phone. |
| Devices | Pair or unpair a phone. Lists paired devices and devices available on the network. |

## What works without a phone

- Opening the window and the Devices page (it lists nothing and says "Looking for devices…").
- With a daemon but no paired phone: Home says "Pair your phone", and the Devices page lets you start pairing from the phone side.
- With a paired phone that is unreachable: Home says it is not reachable and offers "Try again".

## Testing without a phone

`PHONEHUB_MOCK=1` shows a fake phone and `PHONEHUB_PAGE=<id>` (`home`, `notifications`, `apps`, `files`, `devices`) picks the start page. They exist for screenshots and development.

## Options

None of Phone Hub's behaviour is stored in `config.json`. The windows mode choice (resizable or fixed) is remembered in `~/.cache/phonehub/cast-mode`.
