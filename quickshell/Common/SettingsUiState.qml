pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string selectedBarId: "default"

    readonly property var selectedBar: SettingsData.barConfigs.find(bar => bar.id === selectedBarId)
    readonly property var workspaces: selectedBar?.workspaces ?? SettingsData.workspaceSettingsFor(null)

    function setWorkspace(key, value) {
        if (!selectedBar || !(key in workspaces) || workspaces[key] === value)
            return;
        const next = Object.assign({}, workspaces);
        next[key] = value;
        SettingsData.updateBarConfig(selectedBarId, { workspaces: next });
    }

    function setWorkspaceIcon(name, icon) {
        const icons = Object.assign({}, workspaces.workspaceNameIcons);
        if (icon)
            icons[name] = icon;
        else
            delete icons[name];
        setWorkspace("workspaceNameIcons", icons);
    }

    function createBar() {
        if (SettingsData.barConfigs.length >= 4)
            return;
        const id = "bar" + Date.now();
        const template = SettingsData.getBarConfig("default") ?? {};
        const bar = Object.assign({}, template, {
            id,
            name: "Bar " + (SettingsData.barConfigs.length + 1),
            layout: "standard",
            enabled: true,
            visible: true,
            position: template.position ?? SettingsData.Position.Top,
            screenPreferences: ["all"],
            showOnLastDisplay: false
        });
        delete bar.island;
        if (SettingsData.addBarConfig(bar))
            selectedBarId = id;
    }

    function normalizeSelectedBar() {
        if (SettingsData.getBarConfig(selectedBarId))
            return;
        selectedBarId = SettingsData.barConfigs[0]?.id ?? "default";
    }

    Connections {
        target: SettingsData

        function onBarConfigsChanged() {
            root.normalizeSelectedBar();
        }
    }
}
