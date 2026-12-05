# Network & internet

**Settings > Network & internet** and its sub-pages. Everything here talks to NetworkManager through `nmcli`. None of these pages writes to `config.json`; the state lives in NetworkManager.

## Contents

- [Requirements](#requirements)
- [Network & internet (main page)](#network--internet-main-page)
- [Internet (Wi-Fi)](#internet-wi-fi)
- [Network details](#network-details)
- [VPN](#vpn)
- [Hotspot](#hotspot)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| NetworkManager, `nmcli` | Wi-Fi, Ethernet, VPN, hotspot | The pages show empty lists and actions do nothing. |
| `rfkill` | Airplane mode (Bluetooth part) | Airplane mode cannot block Bluetooth. |
| `resolvectl` (systemd-resolved) | Reads the Private DNS mode | The row shows Off or Automatic. |
| `kdialog` | File chooser for VPN import | The Import row cannot open a chooser. |

No row here asks for administrator rights through the shell. NetworkManager may ask for authorisation itself, through your polkit agent, when it changes a system-wide connection.

## Network & internet (main page)

| Row | What it does |
|---|---|
| Internet | Opens the Wi-Fi page. The summary shows the connected network, "Wi-Fi is off", "Airplane mode is on" or "Not connected". |
| Airplane mode | Switch. On: `nmcli radio all off` and `rfkill block bluetooth`. Off: the reverse, and Bluetooth is switched back on. |
| Hotspot | Opens the Hotspot page. The summary shows On or Off. |
| VPN | Opens the VPN page. The summary shows the active VPN or "None". |
| Ethernet | Shows "Connected" with the address and speed, or "Not connected". Informational. |
| Private DNS | Shows whether DNS over TLS is "On (DNS over TLS)", "Automatic" or "Off". Informational. Change it in systemd-resolved, not here. |

## Internet (Wi-Fi)

| Row | What it does |
|---|---|
| Wi-Fi (main switch) | Turns the Wi-Fi radio on or off. |
| Scan for networks (refresh button) | Scans again. |
| Networks | Lists nearby networks with their state (Connecting, Connected, Saved, Secured, Open). Click to connect. A secured network that is not saved opens a password dialog with a **Show password** switch. |
| Add network | Opens a dialog for a hidden or manual network: **Network name (SSID)**, security (None or password), **Password**. |
| Saved networks | Networks NetworkManager already knows, marked Connected or In range. Click one to open its details. |

If a connection fails, a banner says "Connection failed" with a Dismiss button.

## Network details

Opened from a saved network.

| Row | What it does |
|---|---|
| Connect / Disconnect | Connects or disconnects this network. |
| Forget | Deletes the saved profile after a confirmation ("The saved password and settings of this network will be deleted."). |
| Signal strength, Frequency, Security | Read from the access point. "Not in range" when the network is not visible. |
| Auto-connect | Switch. Sets `connection.autoconnect` of the profile. |
| IP address, Gateway, DNS, MAC address | Read-only values of the Wi-Fi device. |

## VPN

| Row | What it does |
|---|---|
| Connections | Lists the VPN profiles NetworkManager has. A switch per profile runs `nmcli connection up` or `down`. |
| Import from file | Opens a chooser for a WireGuard (`.conf`) or OpenVPN (`.ovpn`) file and runs `nmcli connection import`. |

When the list is empty the page says "No VPN connections" and explains the import.

## Hotspot

| Row | What it does |
|---|---|
| Use Wi-Fi hotspot (main switch) | Starts or stops a hotspot with `nmcli device wifi hotspot`, connection name `Hotspot`. |
| Hotspot name | Network name (SSID). |
| Security > Hotspot password | At least 8 characters. Generated when the hotspot first starts. **Show password** reveals it. |
| Speed & compatibility | Automatic, 2.4 GHz (compatible with most devices) or 5 GHz (faster). |

Changes to name, password and band are stored in the `Hotspot` profile and apply the next time the hotspot starts. Many Wi-Fi cards cannot run a hotspot and stay connected to a network at the same time. Wi-Fi may disconnect while the hotspot is on. If the card cannot do it, the page says "Hotspot not available".
