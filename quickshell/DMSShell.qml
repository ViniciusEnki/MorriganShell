pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common
import qs.Modals
import qs.Modals.Changelog
import qs.Modals.Clipboard
import qs.Modals.Common
import qs.Modals.Greeter
import qs.Modals.Settings
import qs.Modals.DankLauncherV2
import qs.Modules
import qs.Modules.AppDrawer
import qs.Modules.DankDash
import qs.Modules.ControlCenter
import qs.Modules.Dock
import qs.Modules.Lock
import qs.Modules.Notepad
import qs.Modules.Notifications.Center
import qs.Widgets
import qs.Modules.Notifications.Popup
import qs.Modules.OSD
import qs.Modules.ProcessList
import qs.Modules.TopBar.Popouts
import qs.Modules.WorkspaceOverlays
import qs.Modules.Settings.DisplayConfig
import qs.Services

Item {
    id: root
    readonly property var log: Log.scoped("DMSShell")
    readonly property var _sessionsServiceRef: SessionsService
    readonly property var _displayServiceRef: DisplayService

    property var core: null

    // Registries - extracted from inline loaders
    readonly property PopoutRegistry popoutRegistry: PopoutRegistry
    readonly property ModalRegistry modalRegistry: ModalRegistry
    readonly property OSDRegistry osdRegistry: OSDRegistry
    readonly property DockManager dockManager: DockManager

    // Desktop widget layer
    DesktopWidgetLayer {}

    // Lock screen
    Lock {
        id: lock
    }

    // Fade to lock windows
    Variants {
        model: Quickshell.screens
        delegate: Loader {
            id: fadeWindowLoader
            required property var modelData
            readonly property FadeToLockWindow loadedWindow: item as FadeToLockWindow
            active: SettingsData.fadeToLockEnabled
            asynchronous: false
            sourceComponent: FadeToLockWindow {
                screen: fadeWindowLoader.modelData
                onFadeCompleted: IdleService.lockRequested()
                onFadeCancelled: root.log.debug("Fade to lock cancelled by user on screen:", fadeWindowLoader.modelData.name)
            }
            Connections {
                target: IdleService
                enabled: fadeWindowLoader.loadedWindow !== null
                function onFadeToLockRequested() { if (fadeWindowLoader.loadedWindow) fadeWindowLoader.loadedWindow.startFade(); }
                function onCancelFadeToLock() { if (fadeWindowLoader.loadedWindow) fadeWindowLoader.loadedWindow.cancelFade(); }
                function onDismissFadeToLock() { if (fadeWindowLoader.loadedWindow) fadeWindowLoader.loadedWindow.dismiss(); }
            }
        }
    }

    // Fade to DPMS windows
    Variants {
        model: Quickshell.screens
        delegate: Loader {
            id: fadeDpmsWindowLoader
            required property var modelData
            readonly property FadeToDpmsWindow loadedWindow: item as FadeToDpmsWindow
            active: SettingsData.fadeToDpmsEnabled
            asynchronous: false
            sourceComponent: FadeToDpmsWindow {
                screen: fadeDpmsWindowLoader.modelData
                onFadeCompleted: IdleService.requestMonitorOff()
                onFadeCancelled: root.log.debug("Fade to DPMS cancelled by user on screen:", fadeDpmsWindowLoader.modelData.name)
            }
            Connections {
                target: IdleService
                enabled: fadeDpmsWindowLoader.loadedWindow !== null
                function onFadeToDpmsRequested() { if (fadeDpmsWindowLoader.loadedWindow) fadeDpmsWindowLoader.loadedWindow.startFade(); }
                function onCancelFadeToDpms() { if (fadeDpmsWindowLoader.loadedWindow) fadeDpmsWindowLoader.loadedWindow.cancelFade(); }
                function onRequestMonitorOn() { if (fadeDpmsWindowLoader.loadedWindow) fadeDpmsWindowLoader.loadedWindow.cancelFade(); }
                function onMonitorsOffChanged() { if (!IdleService.monitorsOff) return; if (fadeDpmsWindowLoader.loadedWindow) fadeDpmsWindowLoader.loadedWindow.dismiss(); }
            }
        }
    }

    // Core connections
    Connections {
        target: root.core
        function on_BarLayoutStateJsonChanged() { dockManager.recreateDock(); }
        function onSurfaceRecoveryPass() { dockManager.recreateDock(); }
    }

    // Login sound timer
    Timer {
        id: loginSoundTimer
        interval: 500
        repeat: false
        onTriggered: AudioService.playLoginSoundIfApplicable()
    }

    // Initialize singletons
    Component.onCompleted: {
        loginSoundTimer.start();

        // Trigger singleton initialization
        PolkitService.polkitAvailable;
        DisplayConfigState.hasOutputBackend;
        PortalService.systemColorScheme;
        IconThemeService.revision;
        DesktopService.isSystemd;
        TrashService.count;
        WallpaperCyclingService.cyclingActive;
        ThemeAutoService.active;
        osdRegistry;

        // Set up modal callbacks
        modalRegistry.executePowerAction = _executePowerAction;
        modalRegistry.lockFromPowerMenu = _lockFromPowerMenu;
        modalRegistry.switchUserFromPowerMenu = _switchUserFromPowerMenu;

        // Set up popout callbacks
        popoutRegistry.executePowerAction = _executePowerAction;
        popoutRegistry.lockFromPowerMenu = _lockFromPowerMenu;
        popoutRegistry.switchUserFromPowerMenu = _switchUserFromPowerMenu;

        // Enable dock
        dockManager.enableDock();

        // Set NotificationPopupManager modelData to primary screen for proper notification positioning
        if (typeof NotificationPopupManager !== "undefined") {
            NotificationPopupManager.modelData = Quickshell.screens[0];
        }
    }

    // Notepad slideouts - screen-specific
    Variants {
        id: notepadSlideoutVariants
        model: SettingsData.getFilteredScreens("notepad")
        delegate: DankSlideout {
            id: notepadSlideout
            title: I18n.tr("Notepad")
            slideoutWidth: 480
            expandable: true
            expandedWidthValue: 960
            edgeGap: SettingsData.notepadEffectiveEdgeGap
            slideEdge: SettingsData.notepadSlideoutSide
            customTransparency: Theme.notepadTransparency
            onIsVisibleChanged: {
                if (isVisible)
                    PopoutService.notepadPopout?.hide();
            }
            content: Component {
                Notepad {
                    slideout: notepadSlideout
                    onHideRequested: notepadSlideout.hide()
                    onPopoutRequested: {
                        notepadSlideout.hide();
                        PopoutService.openNotepadPopout();
                    }
                }
            }
            function toggle() {
                if (isVisible) hide(); else show();
            }
        }
        onInstancesChanged: {
            popoutRegistry.setNotepadSlideouts(instances);
            PopoutService.notepadSlideouts = instances;
        }
        Component.onCompleted: {
            popoutRegistry.setNotepadSlideouts(instances);
            PopoutService.notepadSlideouts = instances;
        }
    }

    // Toast notifications
    Variants {
        model: SettingsData.getFilteredScreens("toast")
        delegate: Toast { visible: ToastService.toastVisible }
    }

    // DMSShell IPC interface for external communication
    DMSShellIPC {
        powerMenuModalLoader: modalRegistry.powerMenuModalLoader
        processListModalLoader: modalRegistry.processListModalLoader
        controlCenterLoader: popoutRegistry.controlCenterLoader
        dankDashPopoutLoader: popoutRegistry.dankDashPopoutLoader
        notepadSlideoutVariants: notepadSlideoutVariants
        hyprKeybindsModalLoader: modalRegistry.hyprKeybindsModalLoader
        topBarRepeater: root.core?.topBarRepeater ?? null
        hyprlandOverviewLoader: root.core?.hyprlandOverviewLoader ?? null
        workspaceRenameModalLoader: modalRegistry.workspaceRenameModalLoader
        windowRuleModalLoader: modalRegistry.windowRuleModalLoader
    }

    // Power action handlers (used by popouts/modals)
    function _executePowerAction(action) {
        PopoutService.closeControlCenter();
        SessionService.executePowerAction(action);
    }

    function _lockFromPowerMenu() {
        PopoutService.closeControlCenter();
        lock.activate();
    }

    function _switchUserFromPowerMenu() {
        modalRegistry.switchUserModalLoader.active = true;
        Qt.callLater(() => {
            if (modalRegistry.switchUserModalLoader.loadedModal)
                modalRegistry.switchUserModalLoader.loadedModal.showFromPowerMenu();
        });
    }

    // Greeter and changelog loaders (modal-like but full-screen)
    Loader {
        id: greeterLoader
        active: false
        readonly property GreeterModal loadedModal: item as GreeterModal
        sourceComponent: GreeterModal {
            onGreeterCompleted: greeterLoader.active = false
            Component.onCompleted: show()
        }
        Component.onCompleted: {
            if (FirstLaunchService.shouldShowGreeter)
                active = true;
        }
        Connections {
            target: FirstLaunchService
            function onGreeterRequested() {
                if (greeterLoader.active && greeterLoader.loadedModal) {
                    greeterLoader.loadedModal.show();
                    return;
                }
                greeterLoader.active = true;
            }
        }
    }

    Loader {
        id: changelogLoader
        active: false
        readonly property ChangelogModal loadedModal: item as ChangelogModal
        sourceComponent: ChangelogModal {
            onChangelogDismissed: changelogLoader.active = false
            Component.onCompleted: show()
        }
        Component.onCompleted: {
            if (ChangelogService.shouldShowChangelog)
                active = true;
        }
        Connections {
            target: ChangelogService
            function onChangelogRequested() {
                if (changelogLoader.active && changelogLoader.loadedModal) {
                    changelogLoader.loadedModal.show();
                    return;
                }
                changelogLoader.active = true;
            }
        }
    }
}