import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Notifications: Do Not Disturb, how pop-ups behave and the bar's unread counter.
 * (Moved here from the Notifications section of the Interface page.)
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)

    ContentSection {
        title: Translation.tr("General")

        ConfigSwitch {
            text: Translation.tr("Do Not Disturb")
            checked: Notifications.silent
            onCheckedChanged: if (checked !== Notifications.silent) Notifications.silent = checked
            StyledToolTip {
                text: Translation.tr("Hide pop-ups. Notifications still arrive in the sidebar")
            }
        }
        SegmentedRow {
            icon: "border_outer"
            title: Translation.tr("Edge light")
            subtitle: Translation.tr("Light around the screen edge for new notifications")
            onClicked: page.openPage("EdgeLightConfig")
        }
        ConfigSwitch {
            text: Translation.tr("Unread count in the bar")
            checked: Config.options.bar.indicators.notifications.showUnreadCount
            onCheckedChanged: Config.options.bar.indicators.notifications.showUnreadCount = checked
            StyledToolTip {
                text: Translation.tr("Show the number of unread notifications next to the bell")
            }
        }
    }

    ContentSection {
        title: Translation.tr("Pop-ups")

        ConfigSpinBox {
            text: Translation.tr("Show for (ms) unless the app sets its own")
            value: Config.options.notifications.timeout
            from: 1000
            to: 60000
            stepSize: 1000
            onValueChanged: Config.options.notifications.timeout = value
        }
        ConfigSwitch {
            text: Translation.tr("Show on one monitor only")
            checked: Config.options.notifications.monitor.enable
            onCheckedChanged: Config.options.notifications.monitor.enable = checked
            StyledToolTip {
                text: Translation.tr("With several monitors, show pop-ups only on the one named below (for example eDP-1)")
            }
        }
        ContentSubsection {
            visible: Config.options.notifications.monitor.enable
            title: Translation.tr("Monitor name")
            ConfigTextField {
                Layout.fillWidth: true
                placeholderText: Translation.tr("Monitor name to show notifications on (e.g., eDP-1)")
                text: Config.options.notifications.monitor.name
                wrapMode: TextEdit.Wrap
                onTextChanged: Config.options.notifications.monitor.name = text
            }
        }
    }
}
