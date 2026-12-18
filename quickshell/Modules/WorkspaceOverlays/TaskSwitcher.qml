pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Common
import qs.Services
import "WorkspaceGeometry.js" as Geometry
import "TaskSwitcherModel.js" as Model

Scope {
    id: root

    required property bool overviewOpen
    readonly property bool blocked: overviewOpen || IdleService.isShellLocked || SessionService.locked || PopoutManager.screenshotActive
    property ShellScreen output: null
    property var groups: []
    property int selected: -1
    readonly property bool opened: output !== null && groups.length > 0
    readonly property var choice: groups[selected] ?? null

    function workspaceOf(toplevel) {
        return toplevel.workspace ?? toplevel.lastIpcObject?.workspace;
    }

    function collectWindows(screen) {
        return Array.from(Hyprland.toplevels.values).filter(t => available(t)).map(t => snapshot(t, screen));
    }

    function available(toplevel) {
        if (!toplevel?.address || !CompositorService._hyprlandToplevelMapped(toplevel))
            return false;
        const workspace = workspaceOf(toplevel);
        return workspace?.id != null && workspace.name !== "special" && !workspace.name?.startsWith("special:");
    }

    function snapshot(toplevel, fallbackScreen) {
        const data = toplevel.lastIpcObject;
        const monitor = toplevel.workspace?.monitor ?? toplevel.monitor;
        const ipc = monitor?.lastIpcObject;
        const screen = Quickshell.screens.find(s => s.name === monitor?.name) ?? fallbackScreen;
        const logical = Geometry.logicalSize(ipc, screen.width, screen.height);
        const appId = toplevel.wayland?.appId || data?.class || data?.initialClass || "";
        const workspace = workspaceOf(toplevel);
        return {
            address: toplevel.address,
            toplevel: toplevel,
            appId: appId,
            workspace: workspace.name || String(workspace.id),
            workspaceId: workspace.id,
            monitor: monitor?.name ?? "",
            viewport: { x: ipc?.x ?? screen.x, y: ipc?.y ?? screen.y, width: logical.width, height: logical.height },
            at: data?.at,
            size: data?.size,
            floating: data?.floating ?? false,
            history: data?.focusHistoryID ?? -1
        };
    }

    function cycle(direction) {
        if (blocked)
            return "BLOCKED";
        if (opened) {
            selected = Model.step(selected, direction, groups.length);
            return "CYCLED";
        }

        const screen = CompositorService.getFocusedScreen();
        if (!screen)
            return "NO_SCREEN";
        const active = Hyprland.activeToplevel?.address;
        const liveWindows = collectWindows(screen);
        if (!liveWindows.length)
            return "NO_WINDOWS";
        groups = Model.workspaces(Model.ordered(liveWindows, active));
        selected = Model.firstIndex(groups, Hyprland.focusedWorkspace?.id ?? Hyprland.activeToplevel?.workspace?.id, direction);
        output = screen;
        Hyprland.refreshToplevels();
        Hyprland.refreshMonitors();
        return "OPENED";
    }

    function cancel() {
        output = null;
        groups = [];
        selected = -1;
    }

    function confirm(index) {
        const group = groups[index];
        if (!opened || blocked || !group)
            return "NO_SELECTION";
        cancel();
        // Release keyboard focus first. Never recreate a workspace emptied meanwhile.
        Qt.callLater(() => {
            if (root.blocked || root.opened || Hyprland.focusedWorkspace?.id === group.id)
                return;
            const client = Hyprland.toplevels.values.find(t => root.available(t) && root.workspaceOf(t).id === group.id);
            if (client) {
                const workspace = root.workspaceOf(client);
                HyprlandService.focusWorkspace(workspace.id > 0 ? workspace.id : "name:" + workspace.name);
            }
        });
        return "CONFIRMED";
    }

    function syncWindows() {
        if (!opened)
            return;
        const liveWindows = collectWindows(output);
        if (!liveWindows.length) {
            cancel();
            return;
        }
        const id = choice?.id;
        groups = Model.workspaces(Model.ordered(liveWindows, Hyprland.activeToplevel?.address), groups);
        selected = Model.retainedIndex(groups, id, selected);
    }

    function selectWorkspace(id) {
        const index = groups.findIndex(group => group.id === id);
        if (index < 0)
            return "NO_WORKSPACE";
        selected = index;
        return "SELECTED";
    }

    // Coalesce per-client updates from one Hyprland refresh into a single rebuild.
    Instantiator {
        model: root.opened ? Hyprland.toplevels : null
        delegate: QtObject {
            required property var modelData
            readonly property var client: modelData?.lastIpcObject
            readonly property var monitor: (modelData?.workspace?.monitor ?? modelData?.monitor)?.lastIpcObject
            onClientChanged: Qt.callLater(root.syncWindows)
            onMonitorChanged: Qt.callLater(root.syncWindows)
        }
    }

    Connections {
        target: Hyprland.toplevels
        enabled: root.opened
        function onValuesChanged() {
            Qt.callLater(root.syncWindows);
        }
    }

    // Also covers a panel that fails to load or never receives keyboard focus.
    Timer {
        interval: 1500
        running: root.opened && !panelLoader.item?.hadFocus
        onTriggered: root.cancel()
    }

    onBlockedChanged: if (blocked && opened) cancel()

    Connections {
        target: Quickshell
        enabled: root.groups.length > 0
        function onScreensChanged() {
            if (!root.output || !Quickshell.screens.includes(root.output))
                root.cancel();
        }
    }

    // Wayland delivers these in order even if Alt is released before the panel maps.
    GlobalShortcut {
        name: "morriganTaskNext"
        description: "Next workspace in TaskSwitcher"
        onPressed: root.cycle(1)
    }

    GlobalShortcut {
        name: "morriganTaskPrevious"
        description: "Previous workspace in TaskSwitcher"
        onPressed: root.cycle(-1)
    }

    GlobalShortcut {
        name: "morriganTaskConfirm"
        description: "Confirm TaskSwitcher selection"
        onPressed: root.confirm(root.selected)
    }

    IpcHandler {
        target: "taskSwitcher"

        function next(): string {
            return root.cycle(1);
        }

        function previous(): string {
            return root.cycle(-1);
        }

        function workspace(id: int): string {
            return root.selectWorkspace(id);
        }

        function confirm(): string {
            return root.confirm(root.selected);
        }

        function cancel(): void {
            root.cancel();
        }

        function status(): string {
            return JSON.stringify({
                open: root.opened,
                count: root.groups.length,
                index: root.selected,
                workspaces: root.groups.length,
                workspace: root.choice?.id ?? null,
                windows: root.groups.reduce((total, group) => total + group.tiles.length, 0),
                previews: root.opened ? panelLoader.item?.previewCount() ?? 0 : 0
            });
        }
    }

    LazyLoader {
        id: panelLoader
        active: root.opened
        component: TaskSwitcherPanel {
            controller: root
        }
    }
}
