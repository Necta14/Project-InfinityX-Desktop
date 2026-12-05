import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * One monitor (pageArgs.name). Changes go through `hyprctl keyword monitor` at runtime and are
 * kept only after the user confirms; the Hyprland config is never written. With
 * II_MONITORS_FAKE the data is a sample and nothing is applied; II_MONITOR_CONFIRM_DEMO=1 opens
 * the confirmation dialog at start (headless screenshots).
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: pageArgs.name ?? Translation.tr("Display")

    MonitorModel {
        id: monitorModel
    }

    readonly property var mon: monitorModel.find(pageArgs.name ?? "")
    readonly property bool fake: monitorModel.fake

    // Current values
    readonly property int curWidth: mon?.width ?? 0
    readonly property int curHeight: mon?.height ?? 0
    readonly property real curRate: mon?.refreshRate ?? 0
    readonly property real curScale: mon?.scale ?? 1
    readonly property int curTransform: mon?.transform ?? 0

    // Modes: "WxH@R.RRHz" -> [{res, rate}]
    readonly property var modes: (mon?.availableModes ?? []).map(s => {
        const m = /^(\d+x\d+)@([\d.]+)Hz$/.exec(s);
        return m ? { res: m[1], rate: Number(m[2]) } : null;
    }).filter(m => m !== null)
    readonly property string curRes: `${curWidth}x${curHeight}`
    readonly property var resolutions: {
        const seen = [];
        for (const m of modes)
            if (!seen.includes(m.res)) seen.push(m.res);
        return seen;
    }
    readonly property var ratesForCurrent: modes.filter(m => m.res === curRes).map(m => m.rate)

    function resLabel(res: string): string {
        return res.replace("x", " × ");
    }
    function nearestRate(res: string, wanted: real): real {
        const rates = modes.filter(m => m.res === res).map(m => m.rate);
        if (rates.length === 0) return wanted;
        return rates.reduce((a, b) => Math.abs(b - wanted) < Math.abs(a - wanted) ? b : a);
    }

    // Applying with confirmation
    property var previous: null // The values to go back to
    property int secondsLeft: 15
    property bool confirmed: false

    function spec(w: int, h: int, rate: real, scale: real, transform: int): string {
        return `${mon.name},${w}x${h}@${rate.toFixed(2)},${mon.x}x${mon.y},${scale},transform,${transform}`;
    }
    function apply(w, h, rate, scale, transform) {
        if (!mon) return;
        previous = spec(curWidth, curHeight, curRate, curScale, curTransform);
        if (!fake) {
            keywordProc.command = ["hyprctl", "keyword", "monitor", spec(w, h, rate, scale, transform)];
            keywordProc.running = true;
        }
        startConfirm();
    }
    function startConfirm() {
        confirmed = false;
        secondsLeft = 15;
        confirmDialog.open();
        countdown.restart();
    }
    function revert() {
        countdown.stop();
        if (!fake && previous) {
            keywordProc.command = ["hyprctl", "keyword", "monitor", previous];
            keywordProc.running = true;
        }
        previous = null;
    }

    Process {
        id: keywordProc
        onExited: HyprlandData.updateMonitors()
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            page.secondsLeft -= 1;
            if (page.secondsLeft <= 0) confirmDialog.close();
        }
    }

    SettingsDialog {
        id: confirmDialog
        title: Translation.tr("Keep these display settings?")
        acceptText: Translation.tr("Keep")
        onAccepted: {
            page.confirmed = true;
            countdown.stop();
            page.previous = null;
        }
        // Closing in any other way (Cancel, Esc, click outside, timeout) goes back
        onClosed: if (!page.confirmed) page.revert()

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: Translation.tr("Going back to the previous settings in %1 seconds.").arg(page.secondsLeft)
            font.pixelSize: Appearance.typescale.bodyLarge.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    Component.onCompleted: {
        if (Quickshell.env("II_MONITOR_CONFIRM_DEMO") && fake) demoTimer.start();
    }
    Timer {
        id: demoTimer
        interval: 300
        onTriggered: page.startConfirm()
    }

    SettingsEmptyState {
        visible: page.mon === null
        icon: "monitor"
        title: Translation.tr("Display not found")
        text: Translation.tr("This display is no longer connected.")
    }

    SettingsHeader {
        visible: page.mon !== null
        icon: (page.mon?.name ?? "").startsWith("eDP") ? "laptop" : "monitor"
        title: page.mon?.name ?? ""
        summary: page.mon?.description ?? ""
    }

    ContentSection {
        visible: page.mon !== null

        ContentSubsection {
            title: Translation.tr("Resolution")
            ConfigSelectionArray {
                currentValue: page.curRes
                onSelected: v => {
                    if (v === page.curRes) return;
                    const [w, h] = v.split("x").map(Number);
                    page.apply(w, h, page.nearestRate(v, page.curRate), page.curScale, page.curTransform);
                }
                options: page.resolutions.map(r => ({ displayName: page.resLabel(r), value: r }))
            }
        }
        ContentSubsection {
            title: Translation.tr("Refresh rate")
            ConfigSelectionArray {
                currentValue: page.nearestRate(page.curRes, page.curRate)
                onSelected: v => {
                    if (v === page.nearestRate(page.curRes, page.curRate)) return;
                    page.apply(page.curWidth, page.curHeight, v, page.curScale, page.curTransform);
                }
                options: page.ratesForCurrent.map(r => ({ displayName: `${r.toFixed(2)} Hz`, value: r }))
            }
        }
        ContentSubsection {
            title: Translation.tr("Scale")
            ConfigSelectionArray {
                currentValue: Number(page.curScale.toFixed(2))
                onSelected: v => {
                    if (v === Number(page.curScale.toFixed(2))) return;
                    page.apply(page.curWidth, page.curHeight, page.curRate, v, page.curTransform);
                }
                options: [0.75, 1, 1.25, 1.5, 1.75, 2, 2.5, 3].map(s => ({ displayName: `${Math.round(s * 100)}%`, value: s }))
            }
        }
        ContentSubsection {
            title: Translation.tr("Orientation")
            ConfigSelectionArray {
                currentValue: page.curTransform
                onSelected: v => {
                    if (v === page.curTransform) return;
                    page.apply(page.curWidth, page.curHeight, page.curRate, page.curScale, v);
                }
                options: [
                    { displayName: Translation.tr("Landscape"), value: 0 },
                    { displayName: Translation.tr("Portrait (90°)"), value: 1 },
                    { displayName: Translation.tr("Landscape, upside down"), value: 2 },
                    { displayName: Translation.tr("Portrait (270°)"), value: 3 }
                ]
            }
        }
    }

    SettingsFooter {
        visible: page.mon !== null
        text: Translation.tr("Changes apply right away and last until Hyprland restarts. To keep them for good, put the same line in your Hyprland configuration (monitor = ...).")
    }
}
