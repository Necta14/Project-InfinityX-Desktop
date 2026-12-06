import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    name: Translation.tr("Internet")
    statusText: Showcase.networkName
    tooltipText: Translation.tr("%1 | Right-click to configure").arg(Showcase.networkName)
    icon: Network.materialSymbol

    toggled: Network.wifiStatus !== "disabled"
    activeState: Network.ethernet || Network.wifiStatus === "connected"
    mainAction: () => Network.toggleWifi()
    hasMenu: true
}
