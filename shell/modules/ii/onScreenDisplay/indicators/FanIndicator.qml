import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

OsdModeIndicator {
    readonly property string reading: {
        let s = `${Fan.temp} °C · ${Fan.rpm} RPM`;
        if (Fan.percent >= 0)
            s += ` · ${Fan.percent}%`;
        return s;
    }

    icon: Fan.available ? Fan.current.icon : "mode_fan_off"
    title: Fan.available ? Translation.tr("Fan · %1").arg(Fan.current.label) : Translation.tr("Fan")
    subtitle: !Fan.available ? Translation.tr("fan-curve.service is not running") : Fan.safety ? Translation.tr("Too hot, following the curve · %1").arg(reading) : reading
    warning: !Fan.available || Fan.safety
    active: Fan.available
    options: Fan.profiles
    currentIndex: Fan.profileIndex
}
