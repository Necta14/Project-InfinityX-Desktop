# Security & privacy

**Settings > Security & privacy** is a read-only overview plus the fingerprint setup. Disk encryption, Secure Boot and the firewall are set up outside the shell.

## Contents

- [Requirements](#requirements)
- [Security & privacy (main page)](#security--privacy-main-page)
- [Fingerprint](#fingerprint)

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| `fprintd` and a fingerprint reader supported by libfprint | Fingerprint page | "No fingerprint reader" or "fprintd isn't responding. Is it installed?" |
| `findmnt`, `lsblk` | Disk encryption check | Shows not encrypted. |
| `ufw` or `firewalld` (as systemd units) | Firewall check | "No firewall is running". |
| UEFI with efivars | Secure Boot check | "Not available on this device". |

## Security & privacy (main page)

| Row | What it shows |
|---|---|
| Device unlock > Screen lock | Password. |
| Device unlock > Fingerprint | Not set up, or the number of saved fingerprints. Opens [Fingerprint](#fingerprint). |
| System security > Disk encryption | Whether the system drive is on an encrypted LUKS device. |
| System security > Secure Boot | On, Off or Not available on this device. |
| System security > Firewall | On (ufw), On (firewalld) or No firewall is running. |
| System security > Security updates | Number of pending updates. Click to open [Software updates](system.md#software-updates). |

| Privacy > Showcase mode | For screenshots and screen recordings. See below. |

The status comes from `scripts/settings/security-status.sh` (no administrator rights).

### Showcase mode

A switch that replaces personal names with generic ones while you take screenshots or record the screen (`showcase.enable` in `config.json`).

| Where | What changes |
|---|---|
| Quick settings, the Wi-Fi list of the sidebar, Settings > Network & internet | The connected network is shown as "Home Wi-Fi"; other networks and saved networks get names such as "Living room" or "Office". The hotspot name is shown as "InfinityX Hotspot" and cannot be edited while the mode is on. |
| The drives button of the bar, Settings > Storage | Volumes are named by their size ("256 GB volume") instead of their labels. |
| File Manager | It restarts (open windows close) and browses a demo home folder with sample files; drives are named "Local Disk" and "Removable Disk" instead of their labels. Pinned folders, remembered tabs and the Dropzone are kept apart from your real ones. |

Only what is displayed changes: connecting, forgetting and every other action still use the real names. Not covered: VPN and Bluetooth names, the device name, notifications, and other applications. The path of a mounted drive still contains its label once you open it.

## Fingerprint

**Settings > Security & privacy > Fingerprint.** Enrolls fingers with `fprintd`.

| Section | What it does |
|---|---|
| Fingerprint Unlock (header) | Explains the state: no reader, reader found, fingerprint added. |
| Your fingers | Two hands. Tap a finger to add a fingerprint ("tap to add") and follow the prompts ("Swipe your finger across the sensor"). Saved fingers are marked. |
| Saved fingerprints | The list. Tap a row to test it or delete it (tap delete twice). **Add fingerprint** shows "x of y used". |
| Test fingerprint | Touch the sensor and see whether the finger is recognised. |
| Use fingerprint for | Switches for where the fingerprint may be used (see below). |
| Sensor | Reader name, scan type (swipe or touch), enrollment touches, capacity, privacy note and whether the service runs. |
| Remove > Delete all fingerprints | Removes every saved fingerprint for your user after a second tap. |

The fingerprints stay on the device: they are stored by `fprintd` (root only) or on the sensor chip.

**Use fingerprint for:**

| Row | Key | Default | Administrator rights |
|---|---|---|---|
| Unlocking the lock screen | `lock.security.fingerprint` | `true` | No. With Hyprlock (`lock.useHyprlock`) its own configuration applies. |
| sudo in the terminal, Authentication dialogs (polkit), Login screen, su | none (PAM files) | | Yes. Changing PAM files is done by `scripts/settings/fingerprint.sh`, which uses `sudo` (it keeps a `.bak-ii` backup). The shell opens it in a terminal so you can type your password. Rows show "On: fingerprint first, then the password (PAM: ...)", "Off: password only" or "Not present on this system". |

The PAM switches edit system files. If you are unsure, leave them alone: the lock screen works without them.
