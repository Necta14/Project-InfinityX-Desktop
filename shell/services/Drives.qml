pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * External drives (USB, SD cards, hot-plugged disks) through udisks2.
 * Live: udev block events and mount table changes trigger a debounced refresh.
 * Actions go through scripts/drives/drives.sh (udisksctl), so removable drives need no root.
 */
Singleton {
    id: root

    readonly property string scriptPath: Quickshell.shellPath("scripts/drives/drives.sh")

    // [{ path, name, title, subtitle, icon, size, tran, volumes: [{ dev, part, label, name, fstype,
    //    size, mounted, mountpoint, readOnly, needsRepair, avail, total, used, encrypted, locked }] }]
    property var drives: []
    readonly property int count: drives.length
    readonly property int mountedCount: drives.reduce((n, d) => n + d.volumes.filter(v => v.mounted).length, 0)
    readonly property bool anyMounted: mountedCount > 0
    property bool ready: false

    // Running actions and their outcome, by device path (a volume, or a whole drive for eject)
    property var pending: ({}) // path -> "mount" | "unmount" | "eject"
    property var messages: ({}) // path -> { kind: "error" | "readOnly", text }
    readonly property bool busy: Object.keys(pending).length > 0

    // Last finished eject, for the "can be removed" banner
    property var lastEjected: null // { name, poweredOff }
    property int ejectSerial: 0

    function refresh() {
        if (listProc.running) {
            listProc.again = true;
            return;
        }
        listProc.running = true;
    }

    function mount(dev) {
        root.run("mount", dev, ["mount", dev], "");
    }
    function unmount(dev) {
        root.run("unmount", dev, ["unmount", dev], "");
    }
    function eject(drivePath) {
        const drive = root.drives.find(d => d.path === drivePath);
        root.run("eject", drivePath, ["eject", drivePath], drive?.title ?? drivePath);
    }
    function ejectAll() {
        for (const d of root.drives)
            if (!root.pending[d.path]) root.eject(d.path);
    }
    function open(mountpoint) {
        if (!mountpoint) return;
        Quickshell.execDetached(["xdg-open", mountpoint]);
    }
    // Passphrases and sudo stay in a terminal, never in the shell
    function unlock(dev) {
        root.runInTerminal(Translation.tr("Unlock drive"), ["unlock", dev]);
    }
    function repair(dev) {
        root.runInTerminal(Translation.tr("Repair drive"), ["repair", dev]);
    }
    function dismissMessage(path) {
        root.setEntry("messages", path, null);
    }

    function runInTerminal(title, args) {
        const wrapper = '"$0" "$@"; s=$?; echo; if [ $s -eq 0 ]; then echo "✔ Done."; else echo "✘ Finished with errors ($s)."; fi; read -n1 -rsp "Press any key to close..."';
        Quickshell.execDetached(["kitty", "--class", "ii-settings-task", "--title", title, "bash", "-c", wrapper, root.scriptPath, ...args]);
    }

    function setEntry(mapName, key, value) {
        const copy = Object.assign({}, root[mapName]);
        if (value === null || value === undefined || value === "") delete copy[key];
        else copy[key] = value;
        root[mapName] = copy;
    }

    function run(kind, key, args, displayName) {
        if (root.pending[key]) return;
        root.setEntry("pending", key, kind);
        root.setEntry("messages", key, null);
        actionComponent.createObject(root, {
            kind: kind,
            key: key,
            displayName: displayName,
            command: [root.scriptPath, ...args]
        });
    }

    function describeError(code, message, busyApps) {
        switch (code) {
        case "DeviceBusy":
            return busyApps ? Translation.tr("In use by %1. Close it, then try again").arg(busyApps)
                : Translation.tr("Still in use. Close the files and windows open on it, then try again");
        case "NotAuthorized":
        case "NotAuthorizedCanObtain":
        case "NotAuthorizedDismissed":
            return Translation.tr("Permission denied");
        case "Cancelled":
            return Translation.tr("Canceled");
        case "SystemDisk":
            return Translation.tr("This drive holds the running system");
        case "NotFound":
            return Translation.tr("The drive was disconnected");
        default:
            if (busyApps) return Translation.tr("In use by %1. Close it, then try again").arg(busyApps);
            return message || Translation.tr("Something went wrong");
        }
    }

    function finishAction(proc, exitCode, output) {
        root.setEntry("pending", proc.key, null);
        const lines = output.trim().split("\n");
        const errorLine = lines.find(l => l.startsWith("error: "));
        const busyLine = lines.find(l => l.startsWith("busy: "));
        if (exitCode !== 0 || errorLine) {
            const body = errorLine ? errorLine.slice(7) : "";
            const space = body.indexOf(" ");
            const code = space > 0 ? body.slice(0, space) : body;
            const message = space > 0 ? body.slice(space + 1) : "";
            root.setEntry("messages", proc.key, {
                kind: "error",
                text: root.describeError(code, message, busyLine ? busyLine.slice(6) : "")
            });
        } else if (proc.kind === "eject") {
            const poweredOff = lines.includes("poweredoff");
            root.lastEjected = { name: proc.displayName, poweredOff: poweredOff };
            root.ejectSerial++;
            Quickshell.execDetached(["notify-send", "-a", Translation.tr("Drives"), "-i", "media-eject",
                Translation.tr("%1 can be removed").arg(proc.displayName),
                poweredOff ? Translation.tr("It was ejected and powered off.") : Translation.tr("It was unmounted. You can unplug it now.")]);
        }
        root.refresh();
    }

    // ---- Parsing ----

    readonly property var systemMounts: ["/", "/boot", "/boot/efi", "/efi", "/home", "/usr", "/var", "[SWAP]"]
    // USB bridge chips report themselves as the vendor; the drive's own model is more useful
    readonly property var bridgeVendor: /^(jmicron|asmedia|realtek|via|genesys|generic|usb|ugreen|norelsys|initio|innostor|jms|ata|sabrent|orico)/i

    function mountsOf(node) {
        return (node?.mountpoints ?? []).filter(m => !!m);
    }
    function descendants(node) {
        const result = [node];
        for (const child of node.children ?? [])
            result.push(...root.descendants(child));
        return result;
    }
    function genericPartLabel(label) {
        return /^(basic data partition|microsoft basic data|primary|linux filesystem|EFI system partition)$/i.test(label ?? "");
    }

    // "SAMSUNG MZNLN512HCJH-00000" -> "Samsung MZNLN512HCJH"
    readonly property var brandNames: ({ "SAMSUNG": "Samsung", "SANDISK": "SanDisk", "KINGSTON": "Kingston", "TOSHIBA": "Toshiba", "WDC": "WD", "CRUCIAL": "Crucial", "INTEL": "Intel", "SEAGATE": "Seagate", "HITACHI": "Hitachi", "LEXAR": "Lexar", "TRANSCEND": "Transcend", "VERBATIM": "Verbatim", "KIOXIA": "Kioxia", "ADATA": "ADATA", "SK": "SK" })
    function prettyModel(model) {
        let m = (model ?? "").trim().replace(/_/g, " ").replace(/-0{3,}\w*$/, "");
        const first = m.split(" ")[0];
        if (root.brandNames[first]) m = root.brandNames[first] + m.slice(first.length);
        return m;
    }

    function formatSize(bytes) {
        const n = Number(bytes) || 0;
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        let v = n;
        while (v >= 1000 && i < units.length - 1) {
            v /= 1000;
            i++;
        }
        const text = v < 10 && i > 0 ? v.toFixed(1).replace(/\.0$/, "") : Math.round(v).toString();
        return `${text} ${units[i]}`;
    }

    function fsName(fstype) {
        const names = { "ntfs": "NTFS", "vfat": "FAT32", "exfat": "exFAT", "ext4": "ext4", "btrfs": "Btrfs", "xfs": "XFS", "f2fs": "F2FS", "crypto_LUKS": "LUKS", "iso9660": "ISO", "udf": "UDF", "hfsplus": "HFS+", "apfs": "APFS" };
        return names[fstype] ?? (fstype ?? "");
    }

    function makeVolume(dev, part, encrypted, locked, readOnlyMounts, dirtyNames) {
        const mounts = root.mountsOf(dev);
        const mountpoint = mounts[0] ?? "";
        // Showcase mode: volume labels are personal, so every volume falls back to its size ("256 GB volume")
        const label = Showcase.enabled ? "" : (dev.label || part.label || (root.genericPartLabel(part.partlabel) ? "" : (part.partlabel ?? "")));
        const fstype = locked ? "crypto_LUKS" : (dev.fstype ?? "");
        const readOnly = mountpoint !== "" && readOnlyMounts.includes(dev.path);
        return {
            dev: dev.path,
            part: part.path,
            label: label,
            name: label || Translation.tr("%1 volume").arg(root.formatSize(part.size)),
            fstype: fstype,
            fsName: root.fsName(fstype),
            size: Number(part.size) || 0,
            mounted: mountpoint !== "",
            mountpoint: mountpoint,
            readOnly: readOnly,
            // Mounted read-only because the kernel found the NTFS volume "dirty": ntfsfix can clear it
            needsRepair: readOnly && fstype === "ntfs" && dirtyNames.includes(dev.kname),
            avail: Number(dev.fsavail) || 0,
            total: Number(dev.fssize) || 0,
            used: Number(dev.fsused) || 0,
            encrypted: encrypted,
            locked: locked,
            mountable: !locked && fstype !== "" && !["swap", "LVM2_member", "linux_raid_member"].includes(fstype)
        };
    }

    function parse(text) {
        const sections = text.split("@@@");
        if (sections.length < 2) return;
        let blockDevices = [];
        let readOnlyMounts = [];
        const dirtyNames = (sections[2] ?? "").split(/\s+/).filter(n => n);
        try {
            blockDevices = JSON.parse(sections[0]).blockdevices ?? [];
            readOnlyMounts = (JSON.parse(sections[1]).filesystems ?? [])
                .filter(f => (f.options ?? "").split(",")[0] === "ro")
                .map(f => f.source);
        } catch (e) {
            console.warn("[Drives] Could not parse lsblk/findmnt output:", e);
            return;
        }

        const result = [];
        for (const disk of blockDevices) {
            if (disk.type !== "disk") continue;
            if (!(disk.hotplug || disk.rm)) continue;
            if (/^(zram|loop|ram)/.test(disk.name)) continue;
            const all = root.descendants(disk);
            // Never offer to eject the disk the system runs from
            if (all.some(n => root.mountsOf(n).some(m => root.systemMounts.includes(m)))) continue;

            const partitions = (disk.children ?? []).filter(c => c.type === "part");
            const candidates = partitions.length > 0 ? partitions : (disk.fstype ? [disk] : []);
            const volumes = [];
            for (const part of candidates) {
                if (!part.fstype || part.fstype === "swap") continue;
                if (part.fstype === "crypto_LUKS") {
                    const clear = (part.children ?? []).find(c => c.type === "crypt");
                    volumes.push(root.makeVolume(clear ?? part, part, true, !clear, readOnlyMounts, dirtyNames));
                } else {
                    volumes.push(root.makeVolume(part, part, false, false, readOnlyMounts, dirtyNames));
                }
            }

            const model = root.prettyModel(disk.model);
            const vendor = (disk.vendor ?? "").trim();
            let name = model;
            if (vendor && !root.bridgeVendor.test(vendor) && !model.toLowerCase().startsWith(vendor.toLowerCase()))
                name = `${vendor} ${model}`.trim();
            const isCard = disk.tran === "mmc" || /^mmcblk/.test(disk.name);
            if (!name) name = isCard ? Translation.tr("SD card") : Translation.tr("External drive");

            // A drive with a single named volume is best known by that name
            const labeled = volumes.filter(v => v.label);
            const title = (volumes.length === 1 && labeled.length === 1) ? labeled[0].label : name;
            const transport = isCard ? Translation.tr("SD card") : (disk.tran ?? "").toUpperCase();
            const subtitleParts = [];
            if (title !== name) subtitleParts.push(name);
            subtitleParts.push(root.formatSize(disk.size));
            if (transport && transport !== name) subtitleParts.push(transport);

            result.push({
                path: disk.path,
                name: name,
                title: title,
                subtitle: subtitleParts.join(" · "),
                icon: isCard ? "sd_card" : (disk.rm ? "usb" : "hard_drive"),
                size: Number(disk.size) || 0,
                tran: disk.tran ?? "",
                volumes: volumes,
                mountedCount: volumes.filter(v => v.mounted).length
            });
        }
        root.drives = result;
        root.ready = true;

        // Forget outcomes for devices that are gone
        const known = new Set();
        for (const d of result) {
            known.add(d.path);
            for (const v of d.volumes) known.add(v.dev);
        }
        const kept = {};
        for (const key of Object.keys(root.messages))
            if (known.has(key)) kept[key] = root.messages[key];
        root.messages = kept;
    }

    // ---- Processes ----

    Process {
        id: listProc
        property bool again: false
        command: [root.scriptPath, "list"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(this.text)
        }
        onExited: {
            if (listProc.again) {
                listProc.again = false;
                listProc.running = true;
            }
        }
    }

    Timer {
        id: debounce
        interval: 350
        onTriggered: root.refresh()
    }

    // Plug / unplug / partition changes
    Process {
        id: udevMonitor
        running: true
        // pdeathsig: the monitor ends with the shell instead of lingering after a restart
        command: ["setpriv", "--pdeathsig", "TERM", "--", "udevadm", "monitor", "--udev", "--subsystem-match=block"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("UDEV")) debounce.restart();
            }
        }
        onExited: monitorRestart.start()
    }

    // Mounts and unmounts (also the ones made by file managers)
    Process {
        id: mountMonitor
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "--", "findmnt", "--poll", "-n", "-o", "ACTION,SOURCE"]
        stdout: SplitParser {
            onRead: line => debounce.restart()
        }
        onExited: monitorRestart.start()
    }

    Timer {
        id: monitorRestart
        interval: 5000
        onTriggered: {
            if (!udevMonitor.running) udevMonitor.running = true;
            if (!mountMonitor.running) mountMonitor.running = true;
        }
    }

    Component {
        id: actionComponent
        Process {
            id: action
            property string kind
            property string key
            property string displayName
            property int exitCode: -1
            property bool streamDone: false
            running: true
            function tryFinish() {
                if (action.exitCode < 0 || !action.streamDone) return;
                root.finishAction(action, action.exitCode, collector.text);
                action.destroy();
            }
            stdout: StdioCollector {
                id: collector
                onStreamFinished: {
                    action.streamDone = true;
                    action.tryFinish();
                }
            }
            onExited: (code, status) => {
                action.exitCode = code;
                action.tryFinish();
            }
        }
    }

    Component.onCompleted: root.refresh()
}
