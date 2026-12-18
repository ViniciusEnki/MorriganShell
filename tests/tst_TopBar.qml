import QtQuick
import QtTest
import "../quickshell/Common/settings/SettingsStore.js" as Store
import "../quickshell/Modules/TopBar/Widgets/WorkspaceSlots.js" as Slots

TestCase {
    name: "TopBar"

    function test_legacyMapAndExport() {
        const root = { settingsConfigVersion: 20 };
        Store.parse(root, {
            barConfigs: {
                default: { name: "Main Bar", enabled: false },
                other: { name: "Bar 2", layout: "frame", workspaces: { showWorkspaceName: true } }
            },
            connectedFrameBarStyleBackups: { other: { borderEnabled: true } },
            keepEnabledWithoutDemand: true
        });
        const general = Store.toJson(root);
        verify(!("barConfigs" in general));
        verify(!("connectedFrameBarStyleBackups" in general));
        compare(general.keepEnabledWithoutDemand, true);

        const exported = Store.toJson(root, {});
        compare(exported.barConfigs.map(b => b.id), ["default", "other"]);
        compare(exported.barConfigs[0].enabled, false);
        compare(exported.barConfigs[1].workspaces.showWorkspaceName, true);
        compare(exported.connectedFrameBarStyleBackups.other.borderEnabled, true);
    }

    function test_frameWithoutBars() {
        const root = {};
        Store.parse(root, { frameEnabled: true });
        compare(root._appliedTopBarState.bars, []);
        compare(root._appliedTopBarState.frame.enabled, true);
    }

    function test_workspaceSlots_data() {
        return [
            { tag: "gaps", ids: [1, 3], minimum: 5, preserve: true, expected: [1, -2, 3, -4, -5] },
            { tag: "compact", ids: [1, 3], minimum: 4, preserve: false, expected: [1, 3, -4, -5] },
            { tag: "named", ids: [1, 2, "dev"], minimum: 3, preserve: true, expected: [1, 2, "dev"] },
            { tag: "empty", ids: [], minimum: 2, preserve: true, expected: [-1, -2] },
            { tag: "sparse", ids: [9999], minimum: 3, preserve: true, expected: [-1, -2, -3, -4, -5, -6, -7, -8, -9, -10, 9999] }
        ];
    }

    function test_workspaceSlots(data) {
        compare(Slots.padded(data.ids, data.minimum, data.preserve, id => id, target => -target), data.expected);
    }
}
