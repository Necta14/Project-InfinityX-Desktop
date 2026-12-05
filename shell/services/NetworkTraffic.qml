pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Network speed from /proc/net/dev. Polls only while at least one widget holds a
 * reference (acquire/release), so nothing runs when the feature is off.
 * Physical links only: loopback, containers, bridges, VMs and VPN tunnels are skipped
 * (the phone also counts non-VPN networks only; a tunnel would double count its carrier).
 */
Singleton {
    id: root

    // Bytes per second over the last interval
    property real rxRate: 0
    property real txRate: 0
    // Cumulative bytes of the counted interfaces
    property real rxTotal: 0
    property real txTotal: 0
    // False until two samples exist
    property bool ready: false

    property int users: 0
    readonly property bool active: users > 0
    readonly property int refreshSeconds: Math.max(1, Config.options?.bar?.networkTraffic?.refreshInterval ?? 2)

    function acquire(): void { users += 1; }
    function release(): void { users = Math.max(0, users - 1); }

    readonly property var ignoredInterfaces: /^(lo|docker\d*|veth.*|br-.*|virbr.*|waydroid.*|vboxnet.*|vmnet.*|tun\d*|tap\d*|wg.*|tailscale.*|CloudflareWARP|ppp\d*|dummy.*|ifb.*)$/

    property var previous: ({}) // interface -> { rx, tx }
    property double previousTime: 0

    function sample(): void {
        fileDev.reload();
        const now = Date.now();
        const current = {};
        let rx = 0, tx = 0, drx = 0, dtx = 0;
        const lines = fileDev.text().split("\n");
        for (let i = 2; i < lines.length; i++) {
            const m = lines[i].match(/^\s*([^:\s]+):\s*(\d+)\s+(?:\d+\s+){7}(\d+)/);
            if (!m || ignoredInterfaces.test(m[1])) continue;
            const r = Number(m[2]), t = Number(m[3]);
            current[m[1]] = { rx: r, tx: t };
            rx += r;
            tx += t;
            // An interface that appeared or was reset has no valid delta
            const old = previous[m[1]];
            if (old && r >= old.rx && t >= old.tx) {
                drx += r - old.rx;
                dtx += t - old.tx;
            }
        }
        const dt = (now - previousTime) / 1000;
        if (previousTime > 0 && dt > 0.2) {
            rxRate = drx / dt;
            txRate = dtx / dt;
            ready = true;
        }
        rxTotal = rx;
        txTotal = tx;
        previous = current;
        previousTime = now;
    }

    onActiveChanged: {
        if (active) return;
        previous = ({});
        previousTime = 0;
        rxRate = 0;
        txRate = 0;
        ready = false;
    }

    Timer {
        interval: root.refreshSeconds * 1000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    FileView { id: fileDev; path: "/proc/net/dev" }

    // Phone-style precision: 100+ no decimals, 10+ one decimal, below two (trailing zeros dropped)
    function formatNumber(v: real): string {
        const d = v >= 100 ? 0 : v >= 10 ? 1 : 2;
        return String(Number(v.toFixed(d)));
    }

    // units: 0 kb/s | 1 Mb/s | 2 kB/s | 3 MB/s | 4 automatic (kB/s, MB/s, GB/s)
    function format(bytesPerSecond: real, units: int): var {
        const b = Math.max(0, bytesPerSecond);
        switch (units) {
        case 0: return { value: formatNumber(b * 8 / 1e3), unit: "kb/s" };
        case 1: return { value: formatNumber(b * 8 / 1e6), unit: "Mb/s" };
        case 3: return { value: formatNumber(b / 1e6), unit: "MB/s" };
        case 4:
            if (b >= 1e9) return { value: formatNumber(b / 1e9), unit: "GB/s" };
            if (b >= 1e6) return { value: formatNumber(b / 1e6), unit: "MB/s" };
            return { value: formatNumber(b / 1e3), unit: "kB/s" };
        default: return { value: formatNumber(b / 1e3), unit: "kB/s" };
        }
    }
}
