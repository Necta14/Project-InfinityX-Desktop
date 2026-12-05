import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

OsdModeIndicator {
    icon: Notifications.silent ? "notifications_paused" : "notifications_active"
    title: Translation.tr("Do Not Disturb")
    subtitle: Notifications.silent ? Translation.tr("On · pop-ups are muted") : Translation.tr("Off")
    active: Notifications.silent
}
