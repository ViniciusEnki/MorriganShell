pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Dock
import qs.Modals.Common
import qs.Services

Singleton {
    id: root
    readonly property var log: Log.scoped("DockManager")

    property bool dockEnabled: false
    property var dockContextMenuLoader: null
    property var dockTrashContextMenuLoader: null
    property var emptyTrashConfirmLoader: null

    Timer {
        id: dockRecreateDebounce
        interval: 500
        repeat: false
        onTriggered: {
            root.dockEnabled = false;
            Qt.callLater(() => {
                root.dockEnabled = true;
            });
        }
    }

    Connections {
        target: (typeof ShellCore !== "undefined" ? ShellCore : null)
        function on_BarLayoutStateJsonChanged() {
            dockRecreateDebounce.restart();
        }

        function onSurfaceRecoveryPass() {
            root.dockEnabled = false;
            Qt.callLater(() => {
                root.dockEnabled = true;
            });
        }
    }

    Connections {
        target: SettingsData
        function onDockShowTrashChanged() {
            if (SettingsData.dockShowTrash) {
                dockTrashContextMenuLoader.active = true;
            }
        }
    }

    Connections {
        target: TrashService
        function onEmptyTrashConfirmRequested(itemCount) {
            emptyTrashConfirmLoader.active = true;
            if (!emptyTrashConfirmLoader.loadedModal)
                return;
            emptyTrashConfirmLoader.loadedModal.showWithOptions({
                title: I18n.tr("Empty Trash"),
                message: I18n.tr("Permanently delete %1 item(s)? This cannot be undone.").arg(itemCount),
                confirmText: I18n.tr("Empty"),
                cancelText: I18n.tr("Cancel"),
                confirmColor: Theme.error,
                onConfirm: () => TrashService.emptyTrash()
            });
        }
    }

    // Dock loader - declarative like original DMSShell
    Loader {
        id: dockLoader
        active: root.dockEnabled
        asynchronous: false

        property var currentPosition: SettingsData.dockPosition
        property bool initialized: false

        sourceComponent: Dock {
            contextMenu: dockContextMenuLoader.item ? dockContextMenuLoader.item : null
            trashContextMenu: dockTrashContextMenuLoader.item ? dockTrashContextMenuLoader.item : null
        }

        onLoaded: {
            if (item) {
                dockContextMenuLoader.active = true;
                if (SettingsData.dockShowTrash) {
                    dockTrashContextMenuLoader.active = true;
                }
            }
        }

        Component.onCompleted: {
            initialized = true;
        }

        onCurrentPositionChanged: {
            if (!initialized)
                return;
            const comp = sourceComponent;
            sourceComponent = null;
            sourceComponent = comp;
        }
    }

    LazyLoader {
        id: dockContextMenuLoader
        active: false
        component: DockContextMenu {
            id: dockContextMenu
        }
    }

    LazyLoader {
        id: dockTrashContextMenuLoader
        active: false
        component: DockTrashContextMenu {
            id: dockTrashContextMenu
        }
    }

    LazyLoader {
        id: emptyTrashConfirmLoader
        active: false
        readonly property ConfirmModal loadedModal: item as ConfirmModal
        component: ConfirmModal {
            id: emptyTrashConfirm
        }
    }

    // Bind to BarWidgetService
    Binding {
        target: BarWidgetService
        property: "dockContextMenu"
        value: dockContextMenuLoader.item
    }
    Binding {
        target: BarWidgetService
        property: "dockTrashContextMenu"
        value: dockTrashContextMenuLoader.item
    }

    Component.onCompleted: {
        dockEnabled = true;
    }

    function enableDock() {
        dockEnabled = true;
    }

    function disableDock() {
        dockEnabled = false;
    }

    function recreateDock() {
        dockEnabled = false;
        Qt.callLater(() => {
            dockEnabled = true;
        });
    }
}