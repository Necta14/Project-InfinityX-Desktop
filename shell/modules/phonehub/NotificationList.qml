import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Connected list of phone notifications; `limit` shows only the newest few (Home page)
SectionCard {
    id: list
    required property var hub
    property int limit: -1
    readonly property int shown: limit > 0 ? Math.min(limit, hub?.notificationCount ?? 0) : (hub?.notificationCount ?? 0)

    visible: shown > 0

    Repeater {
        model: list.hub?.notificationsModel ?? null
        delegate: NotificationCard {
            required property int index
            required property var model
            visible: index < list.shown
            hub: list.hub
            appName: model.appName ?? ""
            title: model.title ?? ""
            notitext: model.notitext ?? ""
            appIcon: model.appIcon ?? ""
            repliable: model.repliable ?? false
            dismissable: model.dismissable ?? false
            dbusInterface: model.dbusInterface ?? null
            first: index === 0
            last: index === list.shown - 1
        }
    }
}
