pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services
import "settings/SettingsSpec.js" as Spec
import "settings/SettingsStore.js" as Store

Singleton {
    id: root
    readonly property var log: Log.scoped("PluginSettings")

    readonly property string _configDir: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation))
    readonly property string settingsFilePath: _configDir + "/dms/plugin_settings.json"

    // Plugin settings - delegated to PluginStateService
    // This singleton provides a SettingsData-compatible API
    // Only persists clipboard settings; launcher plugin settings are in PluginStateService

    // Clipboard
    property bool clipboardClickToPaste: false
    property bool clipboardEnterToPaste: false
    property bool clipboardRememberTypeFilter: false
    property bool clipboardUseOverlayLayer: false
    property string clipboardTypeFilter: "all"
    property var clipboardVisibleEntryActions: ["pin", "edit", "delete"]

    property bool _loading: false
    property bool _hasLoaded: false

    function loadSettings() {
        _loading = true;
        try {
            const fv = settingsFile;
            const txt = fv.text();
            let obj = (txt && txt.trim()) ? JSON.parse(txt) : null;
            if (obj) {
                // Only parse clipboard settings, ignore launcher plugin settings (owned by PluginStateService)
                const clipboardSettings = {
                    clipboardClickToPaste: obj.clipboardClickToPaste,
                    clipboardEnterToPaste: obj.clipboardEnterToPaste,
                    clipboardRememberTypeFilter: obj.clipboardRememberTypeFilter,
                    clipboardUseOverlayLayer: obj.clipboardUseOverlayLayer,
                    clipboardTypeFilter: obj.clipboardTypeFilter,
                    clipboardVisibleEntryActions: obj.clipboardVisibleEntryActions
                };
                Store.parse(root, clipboardSettings);
            }
            _hasLoaded = true;
        } catch (e) {
            log.error("Failed to load plugin settings:", e.message);
        } finally {
            _loading = false;
        }
    }

    function saveSettings() {
        if (_loading || !_hasLoaded)
            return;
        // Only save clipboard settings
        const clipboardSettings = {
            clipboardClickToPaste: clipboardClickToPaste,
            clipboardEnterToPaste: clipboardEnterToPaste,
            clipboardRememberTypeFilter: clipboardRememberTypeFilter,
            clipboardUseOverlayLayer: clipboardUseOverlayLayer,
            clipboardTypeFilter: clipboardTypeFilter,
            clipboardVisibleEntryActions: clipboardVisibleEntryActions
        };
        const json = JSON.stringify(Store.toJson({ clipboardSettings: clipboardSettings }), null, 2);
        // Extract just the clipboard settings for the JSON
        const jsonObj = {
            clipboardClickToPaste: clipboardClickToPaste,
            clipboardEnterToPaste: clipboardEnterToPaste,
            clipboardRememberTypeFilter: clipboardRememberTypeFilter,
            clipboardUseOverlayLayer: clipboardUseOverlayLayer,
            clipboardTypeFilter: clipboardTypeFilter,
            clipboardVisibleEntryActions: clipboardVisibleEntryActions
        };
        settingsFile.setText(JSON.stringify(jsonObj, null, 2));
    }

    FileView {
        id: settingsFile
        path: root.settingsFilePath
        preload: false
        blockLoading: true
        blockWrites: true
        atomicWrites: true
    }

    // Delegate to PluginStateService for launcher plugin settings
    function getPluginAllowWithoutTrigger(pluginId) {
        if (typeof PluginStateService !== "undefined") {
            return PluginStateService.getPluginAllowWithoutTrigger(pluginId);
        }
        return true;
    }

    function setPluginAllowWithoutTrigger(pluginId, allow) {
        if (typeof PluginStateService !== "undefined") {
            PluginStateService.setPluginAllowWithoutTrigger(pluginId, allow);
            return;
        }
    }

    function setLauncherPluginOrder(order) {
        if (typeof PluginStateService !== "undefined") {
            PluginStateService.setLauncherPluginOrder(order);
            return;
        }
    }

    function getOrderedLauncherPlugins(allPlugins) {
        if (typeof PluginStateService !== "undefined") {
            return PluginStateService.getOrderedLauncherPlugins();
        }
        return [];
    }
}