pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modals
import qs.Modals.Changelog
import qs.Modals.Clipboard
import qs.Modals.Greeter
import qs.Modals.Settings
import qs.Modals.DankLauncherV2
import qs.Modules.AppDrawer
import qs.Services

Singleton {
    id: root
    readonly property var log: Log.scoped("ModalRegistry")

    // Callback handlers (set by DMSShell)
    property var executePowerAction: (action) => {}
    property var lockFromPowerMenu: () => {}
    property var switchUserFromPowerMenu: () => {}

    // Modal references
    property var powerMenuModal: null
    property var polkitAuthModal: null

    // Modal loaders - declarative
    property var polkitAuthModalLoader: null

    LazyLoader {
        id: dankLauncherV2ModalLoader
        active: false
        component: DankLauncherV2Modal {
            id: dankLauncherV2Modal
            Component.onCompleted: {
                dankLauncherV2Modal._modalId = Math.random().toString(36).substring(2, 15);
                PopoutService.dankLauncherV2Modal = dankLauncherV2Modal;
                PopoutService._onDankLauncherV2ModalLoaded();
                root.dankLauncherV2Modal = dankLauncherV2Modal;
            }
        }
        Component.onCompleted: {
            PopoutService.dankLauncherV2ModalLoader = dankLauncherV2ModalLoader;
        }
    }

    LazyLoader {
        id: spotlightBarModalLoader
        active: false
        component: DankLauncherV2ModalSpotlight {
            id: spotlightBarModal
            Component.onCompleted: {
                PopoutService.spotlightBarModal = spotlightBarModal;
                PopoutService._onSpotlightBarModalLoaded();
                root.spotlightBarModal = spotlightBarModal;
            }
        }
        Component.onCompleted: {
            PopoutService.spotlightBarModalLoader = spotlightBarModalLoader;
        }
    }

    ClipboardHistoryModal {
        id: clipboardHistoryModal
        Component.onCompleted: PopoutService.clipboardHistoryModal = clipboardHistoryModal
    }

    LazyLoader {
        id: browserPickerModalLoader
        active: false
        readonly property BrowserPickerModal loadedModal: item as BrowserPickerModal
        component: BrowserPickerModal {
            id: browserPickerModal
        }
        Component.onCompleted: {
            PopoutService.browserPickerModalLoader = browserPickerModalLoader;
        }
    }

    LazyLoader {
        id: filePickerModalLoader
        active: false
        readonly property AppPickerModal loadedModal: item as AppPickerModal
        component: AppPickerModal {
            id: filePickerModal
            title: I18n.tr("Open with...")
            viewMode: SettingsData.appPickerViewMode || "grid"
            onViewModeChanged: SettingsData.set("appPickerViewMode", viewMode)
            function shellEscape(str) {
                return "'" + str.replace(/'/g, "'\\''") + "'";
            }
            onApplicationSelected: (app, filePath) => {
                if (!app)
                    return;
                let cmd = app.exec || "";
                const escapedPath = shellEscape(filePath);
                const escapedUri = shellEscape("file://" + filePath);
                let hasField = false;
                if (cmd.includes("%f")) {
                    cmd = cmd.replace("%f", escapedPath);
                    hasField = true;
                } else if (cmd.includes("%F")) {
                    cmd = cmd.replace("%F", escapedPath);
                    hasField = true;
                } else if (cmd.includes("%u")) {
                    cmd = cmd.replace("%u", escapedUri);
                    hasField = true;
                } else if (cmd.includes("%U")) {
                    cmd = cmd.replace("%U", escapedUri);
                    hasField = true;
                }
                cmd = cmd.replace(/%[ikc]/g, "");
                if (!hasField) {
                    cmd += " " + escapedPath;
                }
                log.debug("FilePicker: Launching", cmd);
                Quickshell.execDetached({
                    command: ["sh", "-c", cmd]
                });
            }
        }
        Component.onCompleted: {
            PopoutService.filePickerModalLoader = filePickerModalLoader;
        }
    }

    LazyLoader {
        id: powerMenuModalLoader
        active: false
        component: PowerMenuModal {
            id: powerMenuModal
            onPowerActionRequested: (action, title, message) => root.executePowerAction(action)
            onLockRequested: root.lockFromPowerMenu()
            onSwitchUserRequested: root.switchUserFromPowerMenu()
        }
        onItemChanged: {
            if (item) {
                PopoutService.powerMenuModal = item;
                root.powerMenuModal = item;
                PopoutService._onPowerMenuModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.powerMenuLoader = powerMenuModalLoader;
        }
    }

    LazyLoader {
        id: powerProfileModalLoader
        active: false
        component: PowerProfileModal {
            id: powerProfileModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.powerProfileModal = item;
                root.powerProfileModal = item;
            }
        }
        Component.onCompleted: {
            PopoutService.powerProfileModalLoader = powerProfileModalLoader;
        }
    }

    LazyLoader {
        id: processListModalLoader
        active: false
        component: ProcessListModal {
            id: processListModal
            property bool wasShown: false
            onVisibleChanged: {
                if (visible) {
                    wasShown = true;
                } else if (wasShown) {
                    PopoutService.unloadProcessListModal();
                }
            }
        }
        onItemChanged: {
            if (item) {
                PopoutService.processListModal = item;
                root.processListModal = item;
                PopoutService._onProcessListModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.processListLoader = processListModalLoader;
        }
    }

    LazyLoader {
        id: hyprKeybindsModalLoader
        active: false
        component: KeybindsModal {
            id: keybindsModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.hyprKeybindsModal = item;
                root.hyprKeybindsModal = item;
                PopoutService._onHyprKeybindsModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.hyprKeybindsLoader = hyprKeybindsModalLoader;
        }
    }

    LazyLoader {
        id: workspaceRenameModalLoader
        active: false
        component: WorkspaceRenameModal {
            id: workspaceRenameModal
        }
        onItemChanged: {
            if (item) {
                PopoutService._onWorkspaceRenameModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.workspaceRenameLoader = workspaceRenameModalLoader;
        }
    }

    LazyLoader {
        id: windowRuleModalLoader
        active: false
        component: WindowRuleModal {
            id: windowRuleModal
        }
        onItemChanged: {
            if (item) {
                PopoutService._onWindowRuleModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.windowRuleLoader = windowRuleModalLoader;
        }
    }

    LazyLoader {
        id: switchUserModalLoader
        active: false
        readonly property SwitchUserModal loadedModal: item as SwitchUserModal
        component: SwitchUserModal {
            id: switchUserModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.switchUserModal = item;
                root.switchUserModal = item;
                PopoutService._onSwitchUserModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.switchUserLoader = switchUserModalLoader;
        }
    }

    LazyLoader {
        id: wifiPasswordModalLoader
        active: false
        readonly property WifiPasswordModal loadedModal: item as WifiPasswordModal
        component: WifiPasswordModal {
            id: wifiPasswordModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.wifiPasswordModal = item;
                root.wifiPasswordModal = item;
                PopoutService._onWifiPasswordModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.wifiPasswordLoader = wifiPasswordModalLoader;
        }
    }

    LazyLoader {
        id: wifiQRCodeModalLoader
        active: false
        component: WifiQRCodeModal {
            id: wifiQRCodeModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.wifiQRCodeModal = item;
                root.wifiQRCodeModal = item;
                PopoutService._onWifiQRCodeModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.wifiQRCodeLoader = wifiQRCodeModalLoader;
        }
    }

    LazyLoader {
        id: qrGeneratorModalLoader
        active: false
        component: QRGeneratorModal {
            id: qrGeneratorModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.qrGeneratorModal = item;
                root.qrGeneratorModal = item;
                PopoutService._onQRGeneratorModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.qrGeneratorLoader = qrGeneratorModalLoader;
        }
    }

    LazyLoader {
        id: polkitAuthModalLoader
        active: false
        readonly property PolkitAuthModal loadedModal: item as PolkitAuthModal
        component: PolkitAuthModal {
            id: polkitAuthModal
            Component.onCompleted: {
                PopoutService.polkitAuthModal = polkitAuthModal;
                root.polkitAuthModal = polkitAuthModal;
            }
        }
        onItemChanged: {
            if (item) {
                PopoutService.polkitAuthModal = item;
                root.polkitAuthModal = item;
                PopoutService._onPolkitAuthModalLoaded();
            }
        }
        Component.onCompleted: {
            root.polkitAuthModalLoader = polkitAuthModalLoader;
            PopoutService.polkitAuthLoader = polkitAuthModalLoader;
        }
    }

    LazyLoader {
        id: bluetoothPairingModalLoader
        active: false
        component: BluetoothPairingModal {
            id: bluetoothPairingModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.bluetoothPairingModal = item;
                root.bluetoothPairingModal = item;
                PopoutService._onBluetoothPairingModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.bluetoothPairingLoader = bluetoothPairingModalLoader;
        }
    }

    LazyLoader {
        id: networkInfoModalLoader
        active: false
        component: NetworkInfoModal {
            id: networkInfoModal
        }
        onItemChanged: {
            if (item) {
                PopoutService.networkInfoModal = item;
                root.networkInfoModal = item;
                PopoutService._onNetworkInfoModalLoaded();
            }
        }
        Component.onCompleted: {
            PopoutService.networkInfoLoader = networkInfoModalLoader;
        }
    }

    MuxModal {
        id: muxModal
    }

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