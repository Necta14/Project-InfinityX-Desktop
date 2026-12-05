pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.services

/**
 * Data and actions behind the Network & internet and Connected devices pages.
 * Reads are cheap one-shot nmcli calls started by the pages that need them; nothing here polls.
 * Every change happens only from a function a user click calls.
 * II_NET_FAKE=1 swaps in made-up networks, VPNs, hotspot and Bluetooth devices for screenshots
 * (all actions become no-ops).
 */
Singleton {
    id: root

    readonly property bool fake: Quickshell.env("II_NET_FAKE") === "1"

    // ---- helpers -------------------------------------------------------------------------
    // Splits an `nmcli -t` line on unescaped colons and removes the escapes
    function splitT(line: string): var {
        return line.replace(/\\:/g, "\u0001").split(":").map(s => s.replace(/\u0001/g, ":").replace(/\\\\/g, "\\"));
    }
    function signalIcon(strength: int): string {
        return strength > 83 ? "signal_wifi_4_bar" : strength > 67 ? "network_wifi" : strength > 50 ? "network_wifi_3_bar"
            : strength > 33 ? "network_wifi_2_bar" : strength > 17 ? "network_wifi_1_bar" : "signal_wifi_0_bar";
    }
    function signalLabel(strength: int): string {
        return strength > 66 ? Translation.tr("Excellent") : strength > 45 ? Translation.tr("Good") : strength > 25 ? Translation.tr("Fair") : Translation.tr("Weak");
    }
    function bandLabel(mhz: int): string {
        return mhz >= 5925 ? "6 GHz" : mhz >= 4900 ? "5 GHz" : "2.4 GHz";
    }

    // ---- Wi-Fi ---------------------------------------------------------------------------
    readonly property bool wifiEnabled: fake ? true : Network.wifiEnabled
    readonly property bool scanning: fake ? false : Network.wifiScanning
    readonly property var fakeNetworks: [
        { ssid: "HomeWifi", strength: 82, frequency: 5180, security: "WPA2", active: true, bssid: "" },
        { ssid: "Cafe Guest", strength: 61, frequency: 2437, security: "", active: false, bssid: "" },
        { ssid: "NETGEAR-5G", strength: 55, frequency: 5745, security: "WPA2 WPA3", active: false, bssid: "" },
        { ssid: "Office", strength: 38, frequency: 2412, security: "WPA2", active: false, bssid: "" },
        { ssid: "AndroidAP_4821", strength: 22, frequency: 2462, security: "WPA2", active: false, bssid: "" }
    ]
    // Plain objects: { ssid, strength, frequency, security, active, bssid }, connected first, then by strength
    readonly property var networks: fake ? fakeNetworks : Network.friendlyWifiNetworks.map(n => ({
        ssid: n.ssid, strength: n.strength, frequency: n.frequency, security: n.security, active: n.active, bssid: n.bssid
    }))
    readonly property var activeNetwork: networks.find(n => n.active) ?? null

    property var saved: fake ? [{ name: "HomeWifi" }, { name: "Cafe Guest" }, { name: "Office" }, { name: "Old router" }] : []
    function isSaved(ssid: string): bool {
        return saved.some(s => s.name === ssid);
    }
    function scan(): void {
        if (!fake) Network.rescanWifi();
    }

    property string connectingSsid: ""
    property string connectError: ""
    // password empty = saved profile or open network
    function connect(ssid: string, password: string, hidden: bool): void {
        if (fake || connectProc.running) return;
        connectError = "";
        connectingSsid = ssid;
        connectProc.exec({
            command: ["bash", "-c", 'nmcli dev wifi connect "$II_SSID" ${II_PW:+password "$II_PW"} ${II_HIDDEN:+hidden yes}'],
            environment: { LANG: "C", LC_ALL: "C", II_SSID: ssid, II_PW: password, II_HIDDEN: hidden ? "1" : "" }
        });
    }
    function disconnect(ssid: string): void {
        if (!fake) Quickshell.execDetached(["nmcli", "connection", "down", "id", ssid]);
    }
    function forget(name: string): void {
        if (fake) return;
        forgetProc.exec(["nmcli", "connection", "delete", "id", name]);
    }
    function setAutoconnect(name: string, on: bool): void {
        if (!fake) Quickshell.execDetached(["nmcli", "connection", "modify", "id", name, "connection.autoconnect", on ? "yes" : "no"]);
    }

    function refreshSaved(): void {
        if (!fake) savedProc.running = true;
    }

    Process {
        id: connectProc
        property string err: ""
        stderr: StdioCollector {
            onStreamFinished: connectProc.err = text.trim().split("\n")[0]
        }
        onExited: (code, status) => {
            if (code !== 0)
                root.connectError = err.length > 0 ? err : Translation.tr("Could not connect to “%1”").arg(root.connectingSsid);
            root.connectingSsid = "";
            Network.update();
            root.refreshSaved();
        }
    }
    Process {
        id: forgetProc
        onExited: {
            Network.update();
            root.refreshSaved();
        }
    }
    Process {
        id: savedProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.trim().split("\n")) {
                    const f = root.splitT(line);
                    // The hotspot profile has its own page
                    if (f[1] === "802-11-wireless" && f[0] !== "Hotspot") out.push({ name: f[0] });
                }
                out.sort((a, b) => a.name.localeCompare(b.name));
                root.saved = out;
            }
        }
    }

    // Details of one network (IP, gateway, DNS, MAC, auto-connect), for the details page
    property var details: ({ loaded: false })
    function loadDetails(name: string, active: bool): void {
        if (fake) {
            details = { loaded: true, ip: "192.168.1.42/24", gateway: "192.168.1.1", dns: "192.168.1.1, 1.1.1.1", mac: "A4:6B:B6:12:9C:3E", autoconnect: true };
            return;
        }
        details = { loaded: false };
        detailsAuto.command = ["nmcli", "-g", "connection.autoconnect", "connection", "show", "id", name];
        detailsAuto.running = true;
        if (active) refreshDevices(() => {
            if (!wifiDevice) return;
            detailsProc.command = ["nmcli", "-t", "-f", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR", "device", "show", wifiDevice];
            detailsProc.running = true;
        });
    }
    Process {
        id: detailsAuto
        stdout: StdioCollector {
            onStreamFinished: root.details = Object.assign({}, root.details, { autoconnect: text.trim() !== "no", loaded: true })
        }
    }
    Process {
        id: detailsProc
        stdout: StdioCollector {
            onStreamFinished: {
                const d = { ip: "", gateway: "", mac: "" };
                const dns = [];
                for (const line of text.trim().split("\n")) {
                    const i = line.indexOf(":");
                    const key = line.slice(0, i).replace(/\[\d+\]$/, ""), value = line.slice(i + 1).replace(/\\:/g, ":");
                    if (key === "IP4.ADDRESS" && !d.ip) d.ip = value;
                    else if (key === "IP4.GATEWAY") d.gateway = value;
                    else if (key === "IP4.DNS") dns.push(value);
                    else if (key === "GENERAL.HWADDR") d.mac = value;
                }
                d.dns = dns.join(", ");
                root.details = Object.assign({}, root.details, d);
            }
        }
    }

    // ---- devices (Wi-Fi card, Ethernet) ---------------------------------------------------
    property string wifiDevice: ""
    property bool apSupported: true
    property var ethernet: fake ? { present: true, connected: true, device: "enp3s0", ip: "192.168.1.20/24", speed: "1000 Mb/s" } : { present: false }
    property var afterDevices: null
    function refreshDevices(then: var): void {
        if (fake) { if (then) then(); return; }
        afterDevices = then ?? null;
        devicesProc.running = true;
    }
    Process {
        id: devicesProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                let eth = null;
                let wifi = "";
                for (const line of text.trim().split("\n")) {
                    const [dev, type, state] = root.splitT(line);
                    if (type === "wifi" && !wifi) wifi = dev;
                    else if (type === "ethernet" && !state.startsWith("unmanaged") && !eth) eth = { dev, state };
                }
                root.wifiDevice = wifi;
                if (wifi) {
                    apProc.command = ["nmcli", "-g", "WIFI-PROPERTIES.AP", "device", "show", wifi];
                    apProc.running = true;
                }
                if (eth) {
                    ethProc.eth = eth;
                    ethProc.command = ["nmcli", "-t", "-f", "IP4.ADDRESS,CAPABILITIES.SPEED", "device", "show", eth.dev];
                    ethProc.running = true;
                } else {
                    root.ethernet = { present: false };
                }
                const cb = root.afterDevices;
                root.afterDevices = null;
                if (cb) cb();
            }
        }
    }
    Process {
        id: apProc
        stdout: StdioCollector {
            onStreamFinished: root.apSupported = text.trim() !== "no"
        }
    }
    Process {
        id: ethProc
        property var eth: ({})
        stdout: StdioCollector {
            onStreamFinished: {
                let ip = "", speed = "";
                for (const line of text.trim().split("\n")) {
                    const i = line.indexOf(":");
                    const key = line.slice(0, i).replace(/\[\d+\]$/, "");
                    if (key === "IP4.ADDRESS" && !ip) ip = line.slice(i + 1);
                    else if (key === "CAPABILITIES.SPEED") speed = line.slice(i + 1);
                }
                root.ethernet = { present: true, connected: ethProc.eth.state.startsWith("connected"), device: ethProc.eth.dev, ip, speed };
            }
        }
    }

    // ---- Airplane mode ---------------------------------------------------------------------
    // On when Wi-Fi is off and Bluetooth is off (or absent)
    property bool fakeAirplane: false
    readonly property bool airplane: fake ? fakeAirplane : (!Network.wifiEnabled && !BluetoothStatus.enabled)
    function setAirplane(on: bool): void {
        if (fake) { fakeAirplane = on; return; }
        if (on) {
            Quickshell.execDetached(["nmcli", "radio", "all", "off"]);
            Quickshell.execDetached(["rfkill", "block", "bluetooth"]);
        } else {
            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
            Quickshell.execDetached(["nmcli", "radio", "all", "on"]);
            btPowerOn.start();
        }
    }
    // BlueZ stays powered off after an rfkill unblock; switch the adapter back on
    Timer {
        id: btPowerOn
        interval: 1000
        onTriggered: if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = true
    }

    // ---- VPN -------------------------------------------------------------------------------
    property bool vpnLoaded: fake
    property string vpnError: ""
    property var vpns: fake ? [
        { name: "Work WireGuard", uuid: "f1", type: "wireguard", active: true },
        { name: "Home OpenVPN", uuid: "f2", type: "vpn", active: false }
    ] : []
    readonly property var activeVpn: vpns.find(v => v.active) ?? null
    function refreshVpn(): void {
        if (!fake) vpnProc.running = true;
    }
    function setVpn(uuid: string, on: bool): void {
        if (fake) return;
        vpnToggle.exec(["nmcli", "connection", on ? "up" : "down", "uuid", uuid]);
    }
    function importVpn(path: string): void {
        if (fake) return;
        vpnError = "";
        const type = path.toLowerCase().endsWith(".ovpn") ? "openvpn" : "wireguard";
        vpnImport.exec(["nmcli", "connection", "import", "type", type, "file", path]);
    }
    function pickVpnFile(): void {
        if (!fake) vpnPick.running = true;
    }
    Process {
        id: vpnProc
        command: ["nmcli", "-t", "-f", "NAME,UUID,TYPE,ACTIVE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.trim().split("\n")) {
                    const [name, uuid, type, active] = root.splitT(line);
                    if (type === "vpn" || type === "wireguard") out.push({ name, uuid, type, active: active === "yes" });
                }
                root.vpns = out;
                root.vpnLoaded = true;
            }
        }
    }
    Process {
        id: vpnToggle
        stderr: StdioCollector {
            onStreamFinished: root.vpnError = text.trim().split("\n")[0]
        }
        onExited: root.refreshVpn()
    }
    Process {
        id: vpnPick
        command: ["kdialog", "--getopenfilename", Quickshell.env("HOME"), "*.conf *.ovpn|" + Translation.tr("VPN configuration files")]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim().length > 0) root.importVpn(text.trim())
        }
    }
    Process {
        id: vpnImport
        stderr: StdioCollector {
            onStreamFinished: root.vpnError = text.trim().split("\n")[0]
        }
        onExited: root.refreshVpn()
    }

    // ---- Hotspot ---------------------------------------------------------------------------
    // exists = the "Hotspot" profile is there; psk is read only when the user reveals it
    property var hotspot: fake ? { loaded: true, exists: true, active: false, ssid: "InfinityX-Laptop", band: "", hasPassword: true } : { loaded: false, exists: false, active: false, ssid: "", band: "", hasPassword: false }
    property string hotspotError: ""
    property string hotspotPassword: ""
    function refreshHotspot(): void {
        if (fake) return;
        refreshDevices(() => hotspotListProc.running = true);
    }
    function startHotspot(ssid: string, password: string, band: string): void {
        if (fake || !wifiDevice) return;
        hotspotError = "";
        const cmd = ["nmcli", "device", "wifi", "hotspot", "ifname", wifiDevice, "con-name", "Hotspot"];
        ssid = ssid || (hotspotPending["802-11-wireless.ssid"] ?? "");
        band = band || (hotspotPending["802-11-wireless.band"] ?? "");
        password = password || (hotspotPending["802-11-wireless-security.psk"] ?? "");
        if (ssid) cmd.push("ssid", ssid);
        if (band) cmd.push("band", band);
        if (password) cmd.push("password", password);
        hotspotProc.exec(cmd);
    }
    function stopHotspot(): void {
        if (fake) return;
        hotspotProc.exec(["nmcli", "connection", "down", "id", "Hotspot"]);
    }
    // Edits the stored profile (applies at the next start)
    // Before the profile exists the values wait here and go into the first start
    property var hotspotPending: ({})
    function setHotspotField(field: string, value: string): void {
        if (fake) return;
        if (!hotspot.exists) {
            hotspotPending = Object.assign({}, hotspotPending, { [field]: value });
            hotspot = pendingHotspot();
            return;
        }
        hotspotProc.exec(["nmcli", "connection", "modify", "id", "Hotspot", field, value]);
    }
    function pendingHotspot(): var {
        return { loaded: true, exists: false, active: false, ssid: hotspotPending["802-11-wireless.ssid"] ?? "",
            band: hotspotPending["802-11-wireless.band"] ?? "", hasPassword: (hotspotPending["802-11-wireless-security.psk"] ?? "").length > 0 };
    }
    function revealHotspotPassword(): void {
        if (!fake && !hotspot.exists) { hotspotPassword = hotspotPending["802-11-wireless-security.psk"] ?? ""; return; }
        if (fake) { hotspotPassword = "fake-pass-1234"; return; }
        hotspotPskProc.running = true;
    }
    Process {
        id: hotspotListProc
        command: ["nmcli", "-t", "-f", "NAME,DEVICE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const row = text.trim().split("\n").map(l => root.splitT(l)).find(f => f[0] === "Hotspot");
                if (!row) {
                    root.hotspot = root.pendingHotspot();
                    return;
                }
                hotspotInfoProc.active = row[1].length > 0;
                hotspotInfoProc.running = true;
            }
        }
    }
    Process {
        id: hotspotInfoProc
        property bool active: false
        command: ["nmcli", "-g", "802-11-wireless.ssid,802-11-wireless.band,802-11-wireless-security.psk-flags", "connection", "show", "id", "Hotspot"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                root.hotspot = { loaded: true, exists: true, active: hotspotInfoProc.active, ssid: l[0] ?? "", band: l[1] ?? "", hasPassword: true };
            }
        }
    }
    Process {
        id: hotspotPskProc
        command: ["nmcli", "-s", "-g", "802-11-wireless-security.psk", "connection", "show", "id", "Hotspot"]
        stdout: StdioCollector {
            onStreamFinished: root.hotspotPassword = text.trim()
        }
    }
    Process {
        id: hotspotProc
        stderr: StdioCollector {
            onStreamFinished: root.hotspotError = text.trim().split("\n")[0]
        }
        onExited: root.refreshHotspot()
    }

    // ---- Private DNS (read-only) -----------------------------------------------------------
    // "" = unknown, else "off" | "automatic" | "on"
    property string dnsMode: fake ? "automatic" : ""
    function refreshDns(): void {
        if (!fake) dnsProc.running = true;
    }
    Process {
        id: dnsProc
        command: ["resolvectl", "dnsovertls"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/Global:\s*(\S+)/);
                root.dnsMode = !m ? "" : m[1] === "yes" ? "on" : m[1] === "opportunistic" ? "automatic" : "off";
            }
        }
    }

    // ---- Bluetooth -------------------------------------------------------------------------
    // Fake devices carry the same fields as BluetoothDevice and no-op methods
    function fakeDevice(address: string, name: string, icon: string, paired: bool, connected: bool, battery: real): var {
        return { address, name, icon, paired, connected, trusted: paired, battery, batteryAvailable: battery >= 0, connecting: false, pairing: false,
            connect: () => {}, disconnect: () => {}, pair: () => {}, forget: () => {} };
    }
    readonly property var fakeBt: [
        fakeDevice("AC:12:03:AA:01:10", "WH-1000XM5", "audio-headphones", true, true, 0.8),
        fakeDevice("F4:5C:89:00:7A:21", "Pixel 8", "phone", true, true, 0.55),
        fakeDevice("DC:2C:26:13:44:90", "MX Keys", "input-keyboard", true, false, 0.4),
        fakeDevice("00:1B:66:CC:10:05", "Kitchen speaker", "audio-speaker", true, false, -1),
        fakeDevice("50:1A:C5:22:98:7E", "JBL Flip 6", "audio-speaker", false, false, -1),
        fakeDevice("74:D4:DD:08:5B:FA", "Galaxy Buds2", "audio-headset", false, false, -1)
    ]
    readonly property var btConnected: fake ? fakeBt.filter(d => d.connected) : BluetoothStatus.connectedDevices
    readonly property var btSaved: fake ? fakeBt.filter(d => d.paired && !d.connected) : BluetoothStatus.pairedButNotConnectedDevices
    readonly property var btNearby: (fake ? fakeBt.filter(d => !d.paired) : BluetoothStatus.unpairedDevices)
        .filter(d => !/^([0-9A-Fa-f]{2}[-:]){5}[0-9A-Fa-f]{2}$/.test(d.name ?? ""))
    readonly property bool btAvailable: fake ? true : BluetoothStatus.available
    readonly property bool btEnabled: fake ? true : BluetoothStatus.enabled
    readonly property string btAdapterName: fake ? "infinityx-laptop" : (Bluetooth.defaultAdapter?.name ?? "")
    function btFind(address: string): var {
        if (fake) return fakeBt.find(d => d.address === address) ?? null;
        return Bluetooth.devices.values.find(d => d.address === address) ?? null;
    }
    function btTypeLabel(icon: string): string {
        const i = icon ?? "";
        return i.includes("headset") || i.includes("headphones") ? Translation.tr("Headphones")
            : i.includes("audio") ? Translation.tr("Speaker") : i.includes("phone") ? Translation.tr("Phone")
            : i.includes("mouse") ? Translation.tr("Mouse") : i.includes("keyboard") ? Translation.tr("Keyboard")
            : i.includes("computer") ? Translation.tr("Computer") : i.includes("gaming") ? Translation.tr("Game controller")
            : Translation.tr("Bluetooth device");
    }
    function btSummary(d: var): string {
        if (d.connecting) return Translation.tr("Connecting…");
        if (d.pairing) return Translation.tr("Pairing…");
        const battery = d.batteryAvailable ? Translation.tr("battery %1%").arg(Math.round(d.battery * 100)) : "";
        if (d.connected) return battery ? Translation.tr("Connected · %1").arg(battery) : Translation.tr("Connected");
        if (d.paired) return battery ? Translation.tr("Saved · %1").arg(battery) : Translation.tr("Saved");
        return "";
    }
    function setBtAlias(name: string): void {
        if (!fake) Quickshell.execDetached(["bluetoothctl", "system-alias", name]);
    }
}
