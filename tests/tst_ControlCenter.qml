import QtQuick
import QtTest
import "../quickshell/Common/settings/ControlCenterProfiles.js" as Profiles
import "../quickshell/Modules/ControlCenter/utils/media.js" as Media
import "../quickshell/Common/settings/SettingsStore.js" as Store
import "../quickshell/Common/settings/SettingsSpec.js" as Spec
import "../quickshell/Modules/ControlCenter/utils/layout.js" as Layout

TestCase {
    name: "ControlCenter"

    function test_defaultAndLegacySizes() {
        compare(Spec.SPEC.controlCenterColumns.def, 8);
        compare(Layout.panelWidth(8), 550);
        compare(Layout.size({ id: "wifi", width: 75 }, 8), { w: 6, h: 1 });
        compare(Layout.size({ id: "bluetooth", width: 25 }, 6), { w: 1.5, h: 1 });
        compare(Layout.size({ id: "mediaPlayer", w: 1, h: 1 }, 8), { w: 2, h: 2 });
        compare(Layout.size({ id: "brightnessSlider", w: 1, h: 15 }, 8), { w: 2, h: 8 });
        compare(Layout.size({ id: "wifi", w: 9, h: 1.4 }, 4), { w: 4, h: 1.4 });
        for (const width of [360, 720, 1366, 1920, 5120]) {
            const cap = Layout.columnCap(width);
            verify(cap >= 4 && cap <= 64);
            verify(Layout.panelWidth(cap) <= width - 32);
        }
    }

    function test_decimalGrid() {
        compare(Layout.STEP, 0.1);
        compare(Layout.size({ id: "mediaPlayer", w: 2.13, h: 2.26 }, 8), { w: 2.1, h: 2.3 });
        compare(Layout.size({ id: "userProfile", w: 2, h: 0.6 }, 8), { w: 3, h: 1 });
        verify(!Layout.canGroup("userProfile"));
        const items = [{ w: 4.1, h: 1.1 }, { w: 3.9, h: 1.3 }, { w: 8, h: 1 }];
        const layout = Layout.packCards(items, [0, 1, 2], 8, 518, 8, 60, false, null, Layout.STEP, true);
        compare(layout.slots[1].col, 4.1);
        compare(layout.slots[2].row, 1.3);
        const compact = Layout.shrinkRows(layout, [false, false, true], 36);
        compare(compact.slots[2].h, 36);
        compare(Layout.cellAt(compact, 6.6, 6.8, 2, 2), { col: 0.1, row: 0.1 });
        compare(Layout.rowAt(compact, compact.slots[2].y), 1.3);
        const saved = Layout.mergeLayout(items, [0, 1, 2], Layout.placedItems(items, layout.slots), 8);
        compare(saved[0].width, 51.25);
        compare(JSON.stringify(saved[2].row), "1.3");
    }

    function test_fractionalColumns() {
        const halves = [{ id: "wifi", width: 50 }, { id: "bluetooth", width: 50 }];
        for (let ticks = 40; ticks <= 190; ticks++) {
            const columns = ticks / 10;
            const pair = Layout.sizedItems(halves, columns);
            compare(Math.round((pair[0].w + pair[1].w) * 10), ticks);
            compare(Layout.packCells(pair, [0, 1], columns, null, Layout.STEP, true).rows, 1);
        }
        compare(Layout.sizedItems(halves, 7.9).map(w => w.w), [4, 3.9]);
        compare(Layout.columnCap(590), 8.1);
        compare(Layout.snap(8 - 0.1), 7.9);
    }

    function test_panelGeometry() {
        const prefs = Profiles.defaults;
        for (const space of [280, 320, 565, 566, 597, 706, 902, 1220, 3800, 5300]) {
            for (const requested of [4, 7.9, 8, 20, 64]) {
                const panel = Layout.panelGeometry(space, requested, prefs, false);
                const editor = Layout.panelGeometry(space, requested, prefs, true);
                verify(editor.total <= space && panel.total <= space);
                verify(editor.columns >= 4 && editor.columns <= requested);
                compare(editor.single, space < 566);
                if (!editor.single)
                    verify(editor.total - editor.drawer >= Layout.panelWidth(4));
                if (space >= Layout.panelWidth(requested) + prefs.drawerWidth)
                    compare(editor.columns, requested);
                compare(panel.drawer, 0);
            }
        }
        const limited = Object.assign({}, prefs, {minColumns: 59, maxColumns: 71, drawerWidth: 300});
        compare(Layout.panelGeometry(1200, 4, limited, false).columns, 5.9);
        compare(Layout.panelGeometry(1200, 8, limited, true).columns, 7.1);
        compare(Layout.panelGeometry(1200, 8, limited, true).drawer, 300);
        compare(Layout.panelGeometry(594, 8, limited, true).columns, 4);
    }

    function test_panelHeight() {
        compare(Layout.panelHeight(800, 50, Profiles.defaults, 300), 300);
        compare(Layout.panelHeight(640, 50, Profiles.defaults, 320), 320);
        const limits = {minHeight: 410, maxHeight: 520};
        compare(Layout.panelHeight(800, 230, limits, 300), 410);
        compare(Layout.panelHeight(800, 480, limits, 300), 480);
        compare(Layout.panelHeight(800, 640, limits, 300), 520);
        compare(Layout.panelHeight(340, 600, limits, 300), 340);
    }

    function test_screenLimits() {
        const large = Object.assign({}, Profiles.defaults, {minColumns: 180, maxColumns: 400, minHeight: 900, maxHeight: 1800});
        for (const width of [320, 508, 706, 1334, 2400]) {
            for (const height of [380, 640, 1048, 2160]) {
                const limits = Layout.panelLimits(width, height, large, 300);
                verify(Layout.panelWidth(limits.maxColumns / 10) <= width);
                verify(limits.minColumns <= limits.maxColumns);
                verify(limits.maxHeight <= height);
                verify(limits.minHeight <= limits.maxHeight);
                compare(limits.maxColumns / 10, Layout.panelGeometry(width, 64, large, false).columns);
            }
        }
        compare(large.minColumns, 180);
        compare(large.maxHeight, 1800);
        compare(Layout.panelLimits(900, 600, Profiles.defaults, 320).minHeight, 320);
    }

    function test_surfaceOptions() {
        const style = {sync: false, showBackground: false, blur: false, shadow: true,
            showBorder: true, borderWidth: 4, borderOpacity: 0, outerRadius: 0,
            innerRadius: 28, innerPadding: 0, innerGap: 20};
        verify(Profiles.validAppearance(style));
        for (const invalid of [{showBackground: 0}, {blur: 1}, {borderWidth: 9}, {borderOpacity: -1}, {outerRadius: 49}, {innerGap: 21}])
            verify(!Profiles.validAppearance(Object.assign({}, style, invalid)));
    }

    function test_panelOptions() {
        const profile = Profiles.makeProfile("Main");
        const file = {configVersion: 3, profiles: [profile], activeProfile: 0};
        delete profile.options;
        compare(Profiles.decode(file, false).profiles[0].name, "Main");
        profile.options = {showScrollbar: false, textSpeed: 36, textDelay: 0, minColumns: 51, maxColumns: 51, drawerSide: "right"};
        profile.appearance = {sync: false, opacity: 0, widgetOpacity: 50, drawerOpacity: 90};
        compare(Profiles.decode(JSON.parse(JSON.stringify(file)), false).profiles[0], profile);
        verify(!Profiles.validAppearance({sync: false, opacity: 101}));
        for (const invalid of [null, [], {minColumns: 39}, {minColumns: 81, maxColumns: 80},
                {minHeight: 501, maxHeight: 500}, {textGap: -1}, {textSpeed: 0},
                {showScrollbar: 1}, {drawerSide: "invalid"}, {typo: true}]) {
            profile.options = invalid;
            let rejected = false;
            try { Profiles.decode(file, false); } catch (error) { rejected = true; }
            verify(rejected, JSON.stringify(invalid));
        }
    }

    function test_profilesMigration() {
        const old = {configVersion: 2, controlCenterWidgets: [], controlCenterColumns: 7.9, controlCenterShowAudioPercent: true};
        const data = Profiles.decode(old, false);
        compare(data.activeProfile, 0);
        compare(data.profiles.length, 1);
        compare(data.profiles[0].controlCenterWidgets, []);
        compare(data.profiles[0].controlCenterColumns, 7.9);
        verify(data.profiles[0].appearance.sync);
        verify(data.controlCenterShowAudioPercent);
        verify(!("controlCenterWidgets" in data));
        compare(old.configVersion, 2);
        const v1 = Profiles.decode({configVersion: 1, controlCenterWidgets: []}, false);
        compare(v1.profiles[0].controlCenterWidgets[0].id, "userProfile");
        data.profiles.push(Profiles.makeProfile("Work"));
        data.profiles[1].appearance = {sync: false, padding: 20, gap: 12, radius: 0, accent: "secondary"};
        data.activeProfile = 1;
        const copy = Profiles.decode(Object.assign({configVersion: 3}, data), false);
        compare(copy, data);
    }

    function test_rejectInvalidProfiles() {
        const profile = Profiles.makeProfile("Work");
        const invalid = [
            {configVersion: 4}, {configVersion: 3, activeProfile: 0, profiles: []},
            {configVersion: 3, activeProfile: 2, profiles: [profile]},
            {configVersion: 3, activeProfile: 0, profiles: [profile, profile]},
            {configVersion: 3, activeProfile: 0, profiles: [Object.assign({}, profile, {appearance: {sync: true, gap: -1}})]}
        ];
        for (const source of invalid) {
            let rejected = false;
            try { Profiles.decode(source, false); } catch (error) { rejected = true; }
            verify(rejected);
        }
    }

    function test_artScale() {
        compare(Media.coverSize(510, 204, 16, false, true, 44, 4, 100), 172);
        compare(Media.coverSize(510, 204, 16, false, true, 44, 4, 50), 86);
        compare(Media.coverSize(128, 128, 8, true, true, 38, 4, 100), 40);
        compare(Media.coverSize(128, 128, 8, true, true, 38, 4, 50), 20);
        compare(Media.coverSize(314, 250, 16, false, true, 44, 4, 150), 91);
    }

    function test_idleMedia() {
        const widget = { id: "mediaPlayer" };
        compare(Layout.visibleIndices([widget], false, false), []);
        compare(Layout.visibleIndices([widget], true, false), [0]);
        widget.hideWhenIdle = false;
        compare(Layout.visibleIndices([widget], false, false), [0]);
        widget.enabled = false;
        compare(Layout.visibleIndices([widget], false, false), []);
    }

    function test_resizeLimit() {
        compare(Layout.resizeLimit(536, 60, 8), 8);
        compare(Layout.resizeLimit(535, 60, 8), 7.9);
        compare(Layout.resizeLimit(-12, 60, 8), 0);
        for (let available = 60; available < 540; available++) {
            const units = Layout.resizeLimit(available, 60, 8);
            verify(units * 68 - 8 <= available + 0.001);
            verify((units + 0.1) * 68 - 8 > available - 0.001);
        }
    }

    function test_localMediaPreference() {
        const active = { identity: "Browser", isPlaying: true, trackTitle: "One" };
        const other = { identity: "Music", isPlaying: true, trackTitle: "Two" };
        const players = [active, other];
        compare(Media.selectPlayer(players, active, ""), active);
        compare(Media.selectPlayer(players, active, "Music"), other);
        compare(Media.selectPlayer([active], active, "Music"), active);
        other.isPlaying = false;
        compare(Media.selectPlayer(players, active, "Music"), active);
        compare(Media.selectPlayer([], null, "Music"), null);
    }

    function test_inlineNotificationSize() {
        compare(Layout.size({ id: "notificationCenter", width: 50 }, 8), { w: 4, h: 5 });
        compare(Layout.size({ id: "notificationCenter", w: 1, h: 1 }, 6), { w: 4, h: 3.5 });
    }

    function test_notificationVisibility() {
        const tile = [{ id: "notificationCenter", hideWhenEmpty: true }];
        compare(Layout.visibleIndices(tile, false, false, 0), []);
        compare(Layout.visibleIndices(tile, true, false, 0), [0]);
        compare(Layout.visibleIndices(tile, false, false, 1), [0]);
        tile[0].hideWhenEmpty = false;
        compare(Layout.visibleIndices(tile, false, false, 0), [0]);
    }

    function test_profileMigration() {
        const legacy = [{ id: "diskUsage", mountPath: "/mnt", row: 0, col: 1.5 }, { id: "wifi", row: 1.5, col: 0 }];
        const migrated = Spec.migrateControlCenterWidgets(legacy, false);
        compare(migrated.map(w => w.id), ["userProfile", "diskUsage", "wifi"]);
        compare(migrated[1], { id: "diskUsage", mountPath: "/mnt", row: 1.1, col: 1.5 });
        compare(migrated[2].row, 2.6);
        compare(legacy[1].row, 1.5);
        compare(Spec.migrateControlCenterWidgets(migrated, false), migrated);
        compare(Spec.migrateControlCenterWidgets(legacy, true).map(w => w.id), ["userProfile", "diskUsage", "wifi", "mediaPlayer"]);
        compare(Spec.migrateControlCenterWidgets([], false).map(w => w.id), ["userProfile"]);
    }

    function test_packAndMirror() {
        const items = [{ w: 4.5, h: 1.5, col: 0, row: 0 }, { w: 3.5, h: 1, col: 0, row: 0 },
            { w: 2.5, h: 2 }, { w: 4, h: 1, row: 50000, col: 5 }];
        for (const mirrored of [false, true]) {
            const layout = Layout.packCards(items, [1, 0, 2, 3], 8, 518, 8, 60, mirrored, null, Layout.STEP, true);
            verify(layout.rows <= 5.5);
            layout.slots.forEach((a, i) => {
                verify(a.x >= 0 && a.x + a.w <= layout.width);
                compare(Layout.cellAt(layout, a.x, a.y, a.cols, a.rows), { col: a.col, row: a.row });
                for (const b of layout.slots.slice(i + 1))
                    verify(a.x + a.w <= b.x || b.x + b.w <= a.x || a.y + a.h <= b.y || b.y + b.h <= a.y);
            });
        }
    }

    function test_dragIntoOccupiedCell() {
        const items = [{ w: 4, h: 1, col: 0, row: 0 }, { w: 4, h: 1, col: 0, row: 1 }];
        const origin = Layout.packCells(items, [0, 1], 4, null, Layout.STEP, true).cells;
        const pack = cards => Layout.packCells(cards, [1, 0], 4, null, Layout.STEP, true).cells;
        const target = { col: 0, row: 0 };
        const changed = [items[0], Object.assign({}, items[1], target)];
        const dropped = Layout.dropInto(changed, origin, 1, target, pack, Layout.STEP);
        compare(Layout.placedItems(dropped, pack(dropped)).map(w => w.row), [1, 0]);
    }

    function test_detailClearsTallNeighbor() {
        const layout = Layout.packCards([{ w: 4, h: 1 }, { w: 4, h: 2 }, { w: 8, h: 1 }],
            [0, 1, 2], 8, 518, 8, 60, false, null, Layout.STEP, true);
        const expanded = Layout.insertBand(layout, 0, 100);
        compare(expanded.bandY, 128);
        compare(expanded.slots[2].y, layout.slots[2].y + 100);
        compare(expanded.totalHeight, layout.totalHeight + 100);
    }

    function test_hiddenMembersAndOrphans() {
        const widgets = [{ id: "mediaPlayer" }, { id: "quickTiles", instanceId: "g" },
            { id: "wifi", group: "g" }, { id: "bluetooth", group: "missing" },
            { id: "diskUsage", mountPath: "/mnt", enabled: false }];
        const indices = Layout.visibleIndices(widgets, false, false);
        compare(indices, [1, 3]);
        compare(Layout.visibleIndices(widgets, false, true), [0, 1, 3]);
        compare(Layout.visibleIndices(widgets, true, false), [0, 1, 3, 4]);
        const items = indices.map(i => Object.assign({}, widgets[i], { w: 3, h: 1 }));
        const merged = Layout.mergeLayout(widgets, indices, items, 6);
        compare(merged[1].width, 50);
        compare(merged[2], widgets[2]);
        compare(merged[4].mountPath, "/mnt");
        verify(!("width" in widgets[1]));
    }

    function test_generalSaveAndExport() {
        const legacy = { controlCenterWidgets: [{ id: "wifi", width: 25 }], controlCenterShowAudioPercent: true };
        const root = { settingsConfigVersion: 20, _legacyControlCenterSettings: legacy,
            controlCenterWidgets: [], controlCenterColumns: 6, controlCenterShowAudioPercent: false };
        Store.parse(root, legacy);
        compare(root.controlCenterWidgets, []);
        const general = Store.toJson(root);
        compare(general.controlCenterWidgets, legacy.controlCenterWidgets);
        compare(general.controlCenterShowAudioPercent, true);
        verify(!("controlCenterColumns" in general));
        const exported = Store.toJson(root, {});
        compare(exported.controlCenterWidgets, []);
        compare(exported.controlCenterColumns, 6);
        compare(exported.controlCenterShowAudioPercent, false);
        compare(Object.keys(Spec.SPEC).filter(Spec.isControlCenterKey).length, 18);
    }
}
