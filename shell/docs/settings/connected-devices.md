# Connected devices

**Settings > Connected devices** covers Bluetooth devices and links to Phone Hub and printing. It uses the BlueZ adapter through Quickshell's Bluetooth module and `bluetoothctl`.

## Contents

- [Requirements](#requirements)
- [Connected devices (main page)](#connected-devices-main-page)
- [Device details](#device-details)
- [Connection preferences](#connection-preferences)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| BlueZ and a Bluetooth adapter | Everything on these pages | The page shows "No Bluetooth adapter found". |
| `bluetoothctl` | Changing the adapter name | The name cannot be changed. |
| `kcmshell6` (KDE System Settings modules) | The Printing row | The row is hidden. |
| [Phone Hub](../features/phone-hub.md) (`phonehub.qml` in the shell folder) | The Phone Hub row | The row is hidden. |

No row asks for administrator rights.

## Connected devices (main page)

| Row or section | What it does |
|---|---|
| Connected devices | Devices that are connected now. Click one for its details. Shown only when Bluetooth is on and a device is connected. |
| Pair new device | Starts discovery ("Searching for nearby devices…"). If Bluetooth is off it turns on first. Click again to stop. |
| Available devices | Devices found while pairing. Click one to pair. When pairing finishes the app connects right away. Discovery stops when you leave the page. |
| Saved devices | Paired devices that are not connected. Click one for its details. |
| Connection preferences | Opens [Connection preferences](#connection-preferences). |

The footer shows the name other devices see for this computer.

## Device details

Opened from a device row.

| Row | What it does |
|---|---|
| Connect / Disconnect | Connects or disconnects the device. |
| Forget | Unpairs the device after a confirmation. You have to pair again to use it. |
| Trusted | Switch. A trusted device can connect without asking. |
| Device type, Bluetooth address | Read-only. |

## Connection preferences

| Row | What it does | Key |
|---|---|---|
| Bluetooth | Switch for the adapter power. | none (BlueZ) |
| Device name | Name shown to other devices (`bluetoothctl system-alias`). | none (BlueZ) |
| Phone Hub | Opens Phone Hub (`scripts/phonehub/toggle.sh open`). Hidden when `phonehub.qml` is missing. | none |
| Printing | Opens the KDE printer module (`kcmshell6 kcm_printer_manager`). Hidden when `kcmshell6` is missing. | none |
