import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Read-only view of /sys/class/power_supply/BAT* for the Battery pages (what UPower does not
 * give us: charge limit, cycle count, temperature). Call refresh() to read again.
 * Capacities are in Wh; -1 means "not exposed by this laptop".
 */
Item {
    id: root
    visible: false

    property bool loaded: false
    property string name: ""
    property int endThreshold: -1
    property int startThreshold: -1
    property real designWh: -1
    property real fullWh: -1
    property int cycles: -1
    property string technology: ""
    property real temperature: -1 // Celsius
    property real voltage: -1
    readonly property bool hasLimit: endThreshold >= 0
    readonly property bool hasStartLimit: startThreshold >= 0
    readonly property real healthPercent: designWh > 0 && fullWh > 0 ? Math.min(100, fullWh / designWh * 100) : -1
    readonly property string sysDir: name ? `/sys/class/power_supply/${name}` : ""

    function refresh() {
        reader.running = true;
    }

    function parse(text) {
        const v = {};
        for (const line of text.split("\n")) {
            const i = line.indexOf("=");
            if (i > 0) v[line.slice(0, i)] = line.slice(i + 1).trim();
        }
        const num = (key, scale) => v[key] !== undefined && v[key] !== "" && !isNaN(Number(v[key])) ? Number(v[key]) / scale : -1;
        root.name = v.name ?? "";
        root.endThreshold = num("end", 1);
        root.startThreshold = num("start", 1);
        // Batteries report energy (µWh) or charge (µAh); charge needs the voltage to become Wh
        const volt = num("voltage_min_design", 1e6);
        root.designWh = v.energy_full_design ? num("energy_full_design", 1e6) : (volt > 0 ? num("charge_full_design", 1e6) * volt : -1);
        root.fullWh = v.energy_full ? num("energy_full", 1e6) : (volt > 0 ? num("charge_full", 1e6) * volt : -1);
        root.cycles = num("cycle_count", 1);
        root.technology = v.technology ?? "";
        root.temperature = num("temp", 10);
        root.voltage = num("voltage_now", 1e6);
        root.loaded = true;
    }

    Process {
        id: reader
        // First battery only; every file is optional
        command: ["bash", "-c", `for d in /sys/class/power_supply/BAT*; do [ -d "$d" ] || continue
echo "name=$(basename "$d")"
for k in energy_full_design energy_full charge_full_design charge_full cycle_count technology temp voltage_now voltage_min_design; do
  [ -r "$d/$k" ] && echo "$k=$(cat "$d/$k" 2>/dev/null)"
done
[ -r "$d/charge_control_end_threshold" ] && echo "end=$(cat "$d/charge_control_end_threshold")"
[ -r "$d/charge_control_start_threshold" ] && echo "start=$(cat "$d/charge_control_start_threshold")"
break
done`]
        stdout: StdioCollector {
            onStreamFinished: root.parse(this.text)
        }
    }

    Component.onCompleted: root.refresh()
}
