// Keep the order stable during a switching session, even if the compositor
// changes focus while mapping the overlay.
function ordered(windows, active) {
    function rank(item) {
        if (item.address === active)
            return -1;
        return item.history >= 0 ? item.history : Number.MAX_SAFE_INTEGER;
    }
    return windows.slice().sort((a, b) => rank(a) - rank(b));
}

function step(index, delta, count) {
    return count ? ((index + delta) % count + count) % count : -1;
}

function firstIndex(groups, activeId, direction) {
    const current = groups.findIndex(group => group.id === activeId);
    if (current < 0)
        return direction > 0 ? 0 : groups.length - 1;
    return step(current, direction, groups.length);
}

function retainedIndex(groups, id, fallback) {
    const index = groups.findIndex(group => group.id === id);
    return index >= 0 ? index : Math.min(Math.max(0, fallback), groups.length - 1);
}

function tile(at, size, viewport) {
    if (!at || !size || !(size[0] > 0 && size[1] > 0))
        return null;
    const left = (at[0] - viewport.x) / viewport.width;
    const top = (at[1] - viewport.y) / viewport.height;
    const x = Math.max(0, left);
    const y = Math.max(0, top);
    const right = Math.min(1, left + size[0] / viewport.width);
    const bottom = Math.min(1, top + size[1] / viewport.height);
    return right > x && bottom > y ? { x, y, width: right - x, height: bottom - y } : null;
}

// Frame the visible clients together. Keep floating-only maps at monitor scale
// so a small dialog does not expand to fill the entire workspace.
function frameWorkspace(group) {
    let left = 1, top = 1, right = 0, bottom = 0;
    let hasTiled = false;
    for (const { item, rect } of group.tiles) {
        if (!rect)
            continue;
        hasTiled = hasTiled || !item.floating;
        left = Math.min(left, rect.x);
        top = Math.min(top, rect.y);
        right = Math.max(right, rect.x + rect.width);
        bottom = Math.max(bottom, rect.y + rect.height);
    }
    if (!hasTiled)
        return;

    const width = right - left;
    const height = bottom - top;
    group.aspect *= width / height;
    for (const { rect } of group.tiles) {
        if (!rect)
            continue;
        rect.x = (rect.x - left) / width;
        rect.y = (rect.y - top) / height;
        rect.width /= width;
        rect.height /= height;
    }
}

// The first client in MRU order determines each workspace's initial rank.
// Keep existing workspaces in place even when their most recent client closes.
function workspaces(windows, previous = []) {
    const groups = new Map();
    for (const item of windows) {
        let group = groups.get(item.workspaceId);
        if (!group) {
            group = {
                id: item.workspaceId,
                name: item.workspace,
                monitor: item.monitor,
                aspect: item.viewport.width / item.viewport.height,
                tiles: []
            };
            groups.set(group.id, group);
        }
        group.tiles.push({ item, rect: tile(item.at, item.size, item.viewport) });
    }

    groups.forEach(frameWorkspace);

    const result = [];
    for (const old of previous) {
        if (groups.has(old.id)) {
            result.push(groups.get(old.id));
            groups.delete(old.id);
        }
    }
    return result.concat(Array.from(groups.values()));
}
