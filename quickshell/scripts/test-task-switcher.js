// Run with node quickshell/scripts/test-task-switcher.js. The QML import has no CommonJS exports.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const model = {};
const source = path.join(__dirname, "../Modules/WorkspaceOverlays/TaskSwitcherModel.js");
vm.runInNewContext(fs.readFileSync(source, "utf8"), model, { filename: source });

const input = [
    { address: "a", name: "Editor", title: "Notes", history: -1 },
    { address: "b", name: "Browser", title: "Inbox", history: 2, workspace: "web" },
    { address: "c", name: "Browser", title: "Report", history: 0, monitor: "DP-1" },
    { address: "d", name: "Terminal", appId: "org.term", history: 1 }
];
const windows = model.ordered(input, "d");
const addresses = items => items.map(item => item.address).join("");
assert.equal(addresses(input), "abcd");
assert.equal(addresses(windows), "dcba");
assert.equal(model.step(3, 1, 4), 0);
assert.equal(model.step(0, -1, 4), 3);
assert.equal(model.step(0, -4, 11), 7);
assert.equal(model.step(-1, 1, 0), -1);

const geometry = {};
vm.runInNewContext(fs.readFileSync(path.join(path.dirname(source), "WorkspaceGeometry.js"), "utf8"), geometry);
const portrait = geometry.logicalSize({ width: 2400, height: 1350, transform: 3, scale: 1.5 });
assert.deepEqual({ ...portrait }, { width: 900, height: 1600 });
assert.deepEqual({ ...geometry.logicalSize(null, 1440, 900) }, { width: 1440, height: 900 });
const viewport = { ...portrait, x: -900, y: 100 };
assert.deepEqual({ ...model.tile([-450, 900], [450, 800], viewport) },
    { x: 0.5, y: 0.5, width: 0.5, height: 0.5 });
assert.deepEqual({ ...model.tile([-990, -60], [540, 960], viewport) },
    { x: 0, y: 0, width: 0.5, height: 0.5 });
assert.equal(model.tile([0, 0], [900, 900], viewport), null);
assert.equal(model.tile(null, null, viewport), null);

// Monitor with a 28 px top reservation, 7 px outer gaps and an 8 px split.
const local = { workspaceId: 1, viewport: { x: 0, y: 0, width: 1920, height: 1080 } };
const left = { ...local, at: [7, 35], size: [505, 1038] };
const right = { ...local, at: [520, 35], size: [1393, 1038] };
const [frame] = model.workspaces([left, right]);
const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-9);
near(frame.aspect, 1906 / 1038);
near(frame.tiles[0].rect.y, 0);
near(frame.tiles[0].rect.height, 1);
near(frame.tiles[1].rect.x - frame.tiles[0].rect.width, 8 / 1906);
const dialog = { ...local, floating: true, at: [100, 10], size: [300, 200] };
near(model.workspaces([left, right, dialog])[0].tiles[2].rect.y, 0);
near(model.workspaces([dialog])[0].tiles[0].rect.y, 10 / 1080);
near(model.workspaces([{ ...local, at: [0, 0], size: [1920, 1080] }])[0].aspect, 16 / 9);

// The first two MRU clients share one workspace. One step must skip both.
const clients = windows.map((item, i) => ({
    ...item, viewport, workspaceId: [5, 5, 1, 8][i], at: [-900, 100], size: [900, 1600], floating: i === 1
}));
const groups = model.workspaces(clients);
const ids = list => list.map(group => group.id).join(",");
assert.equal(ids(groups), "5,1,8");
assert.equal(groups[0].aspect, 9 / 16);
assert.equal(groups[0].tiles.length, 2);
assert.equal(groups[0].tiles[1].item.floating, true);
assert.equal(model.firstIndex(groups, 5, 1), 1);
assert.equal(model.firstIndex(groups, 5, -1), 2);
assert.equal(model.firstIndex(groups, undefined, 1), 0);
assert.equal(model.firstIndex(groups, undefined, -1), 2);
assert.equal(model.firstIndex(model.workspaces(clients.slice(0, 2)), 5, 1), 0);
let selected = model.firstIndex(groups, 5, 1);
for (const expected of [1, 8, 5, 1]) {
    assert.equal(groups[selected].id, expected);
    selected = model.step(selected, 1, groups.length);
}
const changed = model.workspaces([clients[3], clients[1], { ...clients[2], workspaceId: 3 }], groups);
assert.equal(ids(changed), "5,8,3");
assert.equal(model.retainedIndex(changed, 8, 2), 1);
assert.equal(model.retainedIndex(changed, 1, 1), 1);
assert.equal(model.retainedIndex([], 5, 0), -1);
console.log("TaskSwitcher model tests passed");
