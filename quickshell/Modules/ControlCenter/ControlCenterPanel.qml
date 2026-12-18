pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Modules.ControlCenter.Components

Item {
    id: panel

    required property var host
    readonly property var geometry: host.panelGeometry
    readonly property string side: SettingsData.centerProfiles.options.drawerSide
    readonly property bool drawerOnLeft: side === "auto" ? host.drawerOnLeft : side === "left"
    readonly property real targetImplicitHeight: Math.max(content.targetImplicitHeight, host.settingsOpen ? 560 : 0)
    implicitHeight: targetImplicitHeight
    clip: true

    ControlCenterContent {
        id: content
        host: panel.host
        visible: !panel.geometry.single
        x: panel.drawerOnLeft ? panel.geometry.drawer : 0
        width: panel.geometry.single ? panel.width : Math.max(0, panel.width - panel.geometry.drawer)
        height: panel.height
    }

    Loader {
        active: panel.host.settingsOpen
        x: panel.drawerOnLeft ? 0 : panel.width - width
        width: panel.geometry.drawer
        height: panel.height
        sourceComponent: CenterSettingsDrawer {
            catalog: content.catalog
            availableWidth: panel.host.availableWidth
            availableHeight: panel.host.availableHeight
            defaultMinHeight: panel.host.defaultMinHeight
            enabled: !content.widgetOptionsOpen
            onCloseRequested: panel.host.settingsOpen = false
        }
    }
}
