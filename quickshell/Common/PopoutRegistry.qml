pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Services
import qs.Modules.ControlCenter
import qs.Modules.Notifications.Center
import qs.Modules.DankDash
import qs.Modules.TopBar.Popouts
import qs.Modules.Settings.DisplayConfig
import qs.Modules.ProcessList
import qs.Modules.AppDrawer
import qs.Modules.Notepad
import qs.Modals
import qs.Modals.Clipboard
import qs.Modals.Settings
import qs.Widgets

Singleton {
    id: root
    readonly property var log: Log.scoped("PopoutRegistry")

    // Callback handlers (set by DMSShell)
    property var executePowerAction: (action) => {}
    property var lockFromPowerMenu: () => {}
    property var switchUserFromPowerMenu: () => {}

    // Popout loaders - declarative
    LazyLoader {
        id: controlCenterLoader
        active: false
        component: ControlCenterPopout {
            id: controlCenterPopout
            colorPickerModal: colorPickerModal
            powerMenuModalLoader: ModalRegistry.powerMenuModalLoader
            onPopoutClosed: PopoutService.unloadControlCenter()
        }
        onItemChanged: {
            if (item) {
                PopoutService.controlCenterPopout = item;
                root.controlCenterPopout = item;
                PopoutService._onControlCenterLoaded();
            }
        }
    }

    LazyLoader {
        id: notificationCenterLoader
        active: false
        component: NotificationCenterPopout {
            id: notificationCenterPopout
            onPopoutClosed: PopoutService.unloadNotificationCenter()
        }
        onItemChanged: {
            if (item) {
                PopoutService.notificationCenterPopout = item;
                root.notificationCenterPopout = item;
                PopoutService._onNotificationCenterLoaded();
            }
        }
    }

    LazyLoader {
        id: appDrawerLoader
        active: false
        component: AppDrawerPopout {
            id: appDrawerPopout
            onPopoutClosed: PopoutService.unloadAppDrawer()
        }
        onItemChanged: {
            if (item) {
                PopoutService.appDrawerPopout = item;
                root.appDrawerPopout = item;
                PopoutService._onAppDrawerLoaded();
            }
        }
    }

    Loader {
        id: dankDashPopoutLoader
        active: false
        asynchronous: false
        sourceComponent: DankDashPopout {
            id: dankDashPopout
            onPopoutClosed: PopoutService._scheduleUnload("dankDash")
        }
        onItemChanged: {
            if (item) {
                PopoutService.dankDashPopout = item;
                PopoutService._onDankDashPopoutLoaded();
                root.dankDashPopout = item;
            }
        }
    }

    LazyLoader {
        id: batteryPopoutLoader
        active: false
        component: BatteryPopout {
            id: batteryPopout
            onPopoutClosed: PopoutService.unloadBattery()
        }
        onItemChanged: {
            if (item) {
                PopoutService.batteryPopout = item;
                root.batteryPopout = item;
                PopoutService._onBatteryLoaded();
            }
        }
    }

    LazyLoader {
        id: layoutPopoutLoader
        active: false
        component: DWLLayoutPopout {
            id: layoutPopout
            onPopoutClosed: PopoutService.unloadLayoutPopout()
        }
        onItemChanged: {
            if (item) {
                PopoutService.layoutPopout = item;
                root.layoutPopout = item;
                PopoutService._onLayoutLoaded();
            }
        }
    }

    LazyLoader {
        id: vpnPopoutLoader
        active: false
        component: VpnPopout {
            id: vpnPopout
            onPopoutClosed: PopoutService.unloadVpn()
        }
        onItemChanged: {
            if (item) {
                PopoutService.vpnPopout = item;
                root.vpnPopout = item;
                PopoutService._onVpnLoaded();
            }
        }
    }

    LazyLoader {
        id: colorPickerPopoutLoader
        active: false
        component: ColorPickerPopout {
            id: colorPickerPopout
            onPopoutClosed: PopoutService.unloadColorPicker()
        }
        onItemChanged: {
            if (item) {
                PopoutService.colorPickerPopout = item;
                root.colorPickerPopout = item;
                PopoutService._onColorPickerLoaded();
            }
        }
    }

    LazyLoader {
        id: processListPopoutLoader
        active: false
        component: ProcessListPopout {
            id: processListPopout
            onPopoutClosed: PopoutService.unloadProcessListPopout()
        }
        onItemChanged: {
            if (item) {
                PopoutService.processListPopout = item;
                root.processListPopout = item;
                PopoutService._onProcessListPopoutLoaded();
            }
        }
    }

    LazyLoader {
        id: clipboardHistoryPopoutLoader
        active: false
        component: ClipboardHistoryPopout {
            id: clipboardHistoryPopout
            onPopoutClosed: PopoutService.unloadClipboardHistoryPopout()
        }
        onItemChanged: {
            if (item) {
                PopoutService.clipboardHistoryPopout = item;
                root.clipboardHistoryPopout = item;
                PopoutService._onClipboardHistoryLoaded();
            }
        }
    }

    LazyLoader {
        id: settingsModalLoader
        active: false
        component: SettingsModal {
            id: settingsModal
            property bool wasShown: false
            onVisibleChanged: {
                if (visible) {
                    wasShown = true;
                } else if (wasShown) {
                    Qt.callLater(() => PopoutService.unloadSettingsNow());
                }
            }
            Component.onCompleted: {
                PopoutService.settingsModal = settingsModal;
                PopoutService._onSettingsModalLoaded();
                root.settingsModal = settingsModal;
            }
        }
        onItemChanged: {
            if (item) {
                PopoutService.settingsModal = item;
                PopoutService._onSettingsModalLoaded();
                root.settingsModal = item;
            }
        }
    }

    LazyLoader {
        id: notepadPopoutLoader
        active: false
        component: NotepadPopoutWindow {
            id: notepadPopout
            Component.onCompleted: {
                PopoutService.notepadPopout = notepadPopout;
                PopoutService._onNotepadPopoutLoaded();
                root.notepadPopout = notepadPopout;
            }
        }
        onItemChanged: {
            if (item) {
                PopoutService.notepadPopout = item;
                PopoutService._onNotepadPopoutLoaded();
                root.notepadPopout = item;
            }
        }
    }

    LazyLoader {
        id: powerMenuPopoutLoader
        active: false
        component: PowerMenuPopout {
            id: powerMenuPopout
            onPowerActionRequested: action => root.executePowerAction(action)
            onLockRequested: root.lockFromPowerMenu()
            onSwitchUserRequested: root.switchUserFromPowerMenu()
            onPopoutClosed: PopoutService.unloadPowerMenuPopout()
        }
        onItemChanged: {
            if (item) {
                PopoutService.powerMenuPopout = item;
                root.powerMenuPopout = item;
                PopoutService._onPowerMenuPopoutLoaded();
            }
        }
    }

    LazyLoader {
        id: systemUpdateLoader
        active: false
        component: SystemUpdatePopout {
            id: systemUpdatePopout
            onPopoutClosed: {
                if (systemUpdatePopout._reopenAfterUpgrade)
                    return;
                PopoutService.unloadSystemUpdate();
            }
        }
        onItemChanged: {
            if (item) {
                PopoutService.systemUpdatePopout = item;
                PopoutService.systemUpdateLoader = systemUpdateLoader;
                root.systemUpdatePopout = item;
                PopoutService._onSystemUpdateLoaded();
            }
        }
    }

    // Shared modal components (used by popouts) - declarative
    DankColorPickerModal {
        id: colorPickerModal
        Component.onCompleted: PopoutService.colorPickerModal = colorPickerModal
    }

    ClipboardHistoryModal {
        id: clipboardHistoryModal
        Component.onCompleted: PopoutService.clipboardHistoryModal = clipboardHistoryModal
    }

    NotificationModal {
        id: notificationModal
        Component.onCompleted: PopoutService.notificationModal = notificationModal
    }

    MuxModal {
        id: muxModal
    }

    // Popout instances
    property var controlCenterPopout: null
    property var notificationCenterPopout: null
    property var appDrawerPopout: null
    property var dankDashPopout: null
    property var batteryPopout: null
    property var layoutPopout: null
    property var vpnPopout: null
    property var colorPickerPopout: null
    property var processListPopout: null
    property var clipboardHistoryPopout: null
    property var settingsModal: null
    property var notepadPopout: null
    property var powerMenuPopout: null
    property var systemUpdatePopout: null

    // Notepad slideouts
    property var notepadSlideouts: []

    // Deferred unload management
    property var _pendingUnloads: ({})
    property var _deferredUnloaders: ({})

    Component.onCompleted: {
        _deferredUnloaders = {
            "dankDash": () => _unloadPopoutNow("dankDashPopout", "dankDashPopoutLoader"),
            "controlCenter": () => _unloadPopoutNow("controlCenterPopout", "controlCenterLoader"),
            "notificationCenter": () => _unloadPopoutNow("notificationCenterPopout", "notificationCenterLoader"),
            "appDrawer": () => _unloadPopoutNow("appDrawerPopout", "appDrawerLoader"),
            "processList": () => _unloadPopoutNow("processListPopout", "processListPopoutLoader"),
            "battery": () => _unloadPopoutNow("batteryPopout", "batteryPopoutLoader"),
            "vpn": () => _unloadPopoutNow("vpnPopout", "vpnPopoutLoader"),
            "colorPicker": () => _unloadPopoutNow("colorPickerPopout", "colorPickerPopoutLoader"),
            "powerMenuPopout": () => _unloadPopoutNow("powerMenuPopout", "powerMenuPopoutLoader"),
            "systemUpdate": () => _unloadPopoutNow("systemUpdatePopout", "systemUpdateLoader"),
            "layout": () => _unloadPopoutNow("layoutPopout", "layoutPopoutLoader"),
            "clipboardHistory": () => _unloadPopoutNow("clipboardHistoryPopout", "clipboardHistoryPopoutLoader"),
            "settings": () => unloadSettingsNow()
        };

        // Initialize PopoutService loader references immediately so they're available
        // before any loader is activated (buttons use PopoutService.*Loader directly)
        PopoutService.controlCenterLoader = controlCenterLoader;
        PopoutService.notificationCenterLoader = notificationCenterLoader;
        PopoutService.appDrawerLoader = appDrawerLoader;
        PopoutService.dankDashPopoutLoader = dankDashPopoutLoader;
        PopoutService.dankDashLoader = dankDashPopoutLoader; // Alias for async mechanism
        PopoutService.batteryPopoutLoader = batteryPopoutLoader;
        PopoutService.layoutPopoutLoader = layoutPopoutLoader;
        PopoutService.vpnPopoutLoader = vpnPopoutLoader;
        PopoutService.colorPickerPopoutLoader = colorPickerPopoutLoader;
        PopoutService.processListPopoutLoader = processListPopoutLoader;
        PopoutService.processListLoader = processListPopoutLoader; // Alias for async mechanism
        PopoutService.clipboardHistoryPopoutLoader = clipboardHistoryPopoutLoader;
        PopoutService.settingsModalLoader = settingsModalLoader;
        PopoutService.notepadPopoutLoader = notepadPopoutLoader;
        PopoutService.powerMenuPopoutLoader = powerMenuPopoutLoader;
        PopoutService.powerMenuLoader = powerMenuPopoutLoader; // Alias for async mechanism
        PopoutService.systemUpdateLoader = systemUpdateLoader;

        // Connect session/lock events for deferred unloading
        SessionService.sessionLocked.connect(_flushPendingUnloads);
        IdleService.monitorsOffChanged.connect(() => {
            if (IdleService.monitorsOff)
                _flushPendingUnloads();
        });
    }

    function _scheduleUnload(key) {
        _pendingUnloads[key] = true;
    }

    function _flushPendingUnloads() {
        var keys = Object.keys(_pendingUnloads);
        _pendingUnloads = ({});
        for (var i = 0; i < keys.length; i++) {
            var unload = _deferredUnloaders[keys[i]];
            if (unload)
                unload();
        }
    }

    function _unloadPopoutNow(popoutName, loaderName) {
        var loader = root[loaderName];
        if (!loader)
            return;
        var popout = root[popoutName];
        if (popout && (popout.shouldBeVisible === true || popout.isClosing === true))
            return;
        root[popoutName] = null;
        loader.active = false;
    }

    function unloadSettingsNow() {
        if (!settingsModalLoader)
            return;
        if (settingsModal && settingsModal.visible)
            return;
        delete _pendingUnloads["settings"];
        settingsModal = null;
        settingsModalLoader.active = false;
    }

    // Notepad slideouts management
    function setNotepadSlideouts(slideouts) {
        notepadSlideouts = slideouts;
        PopoutService.notepadSlideouts = slideouts;
    }
}
