//@ pragma UseQApplication
import QtQuick
import QtQuick.Controls
import qs.modules.ii.edgeLight

// Compile probe (plus one run of play()): PanelWindow cannot show in cage, but the component must load
ApplicationWindow {
    visible: true
    width: 200
    height: 100
    Component { id: probe; EdgeLight {} }
    Component.onCompleted: { console.log("EDGELIGHT PROBE:", probe.status === Component.Ready ? "ok" : probe.errorString()); if (probe.status === Component.Ready) { const o = probe.createObject(null); o.play(); } }
}
