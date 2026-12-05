import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

HubPage {
    id: page

    NotificationList {
        hub: page.hub
    }

    EmptyState {
        visible: (page.hub?.notificationCount ?? 0) === 0
        icon: "notifications_off"
        shape: MaterialShape.Shape.Cookie7Sided
        title: Translation.tr("All caught up")
        text: page.hub?.connected ? Translation.tr("Notifications from your phone appear here and in the shell's notification center. You can reply to messages right from the laptop.")
            : Translation.tr("Connect your phone to see its notifications here.")
    }
}
