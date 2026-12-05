pragma Singleton

import QtQuick
import qs.services
import qs.modules.common

/**
 * Catalog of the clock styles: the lock screen's (value stored in
 * Config.options.background.widgets.clock.styleLocked) and the desktop's (`style`).
 * "android", "cookie" and "digital" are the older built-in clocks (their own components);
 * every other id is drawn by LockClockStyle, which the lock screen and the desktop widget
 * (both through ClockFace) and the settings preview/picker use.
 * `lock` / `desktop` tell where a style is offered.
 */
QtObject {
    readonly property var builtinIds: ["android", "cookie", "digital"]

    readonly property var styles: [
        { id: "android", name: Translation.tr("Android"), description: Translation.tr("Hours over minutes in a rounded, heavy font, like Android 17") },
        { id: "cookie", name: Translation.tr("Cookie"), description: Translation.tr("Analog clock on a cookie shape") },
        { id: "digital", name: Translation.tr("Digital"), description: Translation.tr("Plain digital clock with the date below") },
        { id: "tallstack", name: Translation.tr("Tall Stack"), description: Translation.tr("Huge condensed digits on two rows, hours tinted and minutes plain") },
        { id: "thinleft", name: Translation.tr("Thin Left"), description: Translation.tr("Slim left-aligned clock with the weekday and date below") },
        { id: "overlap", name: Translation.tr("Overlap Duo"), description: Translation.tr("Thick two-tone digits, the minutes overlapping the hours") },
        { id: "outline", name: Translation.tr("Outline"), description: Translation.tr("Hollow outlined digits with the date underneath") },
        { id: "datefirst", name: Translation.tr("Date Focus"), description: Translation.tr("Small clock on top, a big weekday and date below") },
        { id: "capsules", name: Translation.tr("Capsules"), description: Translation.tr("Hours and minutes in two rounded tiles") },
        { id: "compact", name: Translation.tr("Compact"), description: Translation.tr("Small one-line clock with the weekday and date beside it"), lock: false },
        { id: "seconds", name: Translation.tr("With Seconds"), description: Translation.tr("Light digits with a live seconds counter, the date below"), lock: false }
    ]

    // Styles offered for a target: "lock" (lock screen) or "desktop" (the clock on the wallpaper)
    function forTarget(target) {
        return styles.filter(style => style[target] !== false);
    }
    function isCustom(id) {
        return builtinIds.indexOf(id) < 0;
    }
    function indexOf(id) {
        for (let i = 0; i < styles.length; i++)
            if (styles[i].id === id) return i;
        return 0;
    }
    function nameOf(id) {
        return styles[indexOf(id)].name;
    }
}
