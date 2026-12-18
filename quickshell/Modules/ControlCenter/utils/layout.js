// Adapted from DankMaterialShell 2.1 (Avenge Media LLC, MIT).
var STEP = 0.1;

// Convert integer ticks back by division so e.g. 3 ticks display and persist as 0.3.
function fromTicks(ticks, step) {
    return ticks / Math.round(1 / step);
}

function snap(value, step = STEP) {
    return fromTicks(Math.round(value * Math.round(1 / step)), step);
}

function packCells(cards, order, columns, isAvailable, step = 1, gravity = false) {
    const steps = Math.round(columns / step);
    const cells = [];
    const taken = [];
    let rows = 0;

    for (let p = 0; p < order.length; p++) {
        const sourceIndex = order[p];
        const card = cards[sourceIndex];
        if (!card)
            continue;
        if (isAvailable && !isAvailable(card.id)) {
            cells[sourceIndex] = null;
            continue;
        }

        const w = Math.max(1, Math.min(steps, Math.round((card.w || 1) / step)));
        const h = Math.max(1, Math.round((card.h || 1) / step));
        const cell = positioned(card) ? settle(taken, Math.max(0, Math.min(steps - w, Math.round(card.col / step))), Math.max(0, Math.min(Math.round(card.row / step), Math.ceil(cards.length * 8 / step))), w, h) : firstFit(taken, steps, w, h);
        taken.push(cell);
        cells[sourceIndex] = cell;
    }

    if (gravity)
        compact(taken);
    for (let i = 0; i < cells.length; i++) {
        const cell = cells[i];
        if (!cell)
            continue;
        rows = Math.max(rows, cell.y + cell.h);
        cells[i] = {
            "col": fromTicks(cell.x, step),
            "row": fromTicks(cell.y, step),
            "cols": fromTicks(cell.w, step),
            "rows": fromTicks(cell.h, step)
        };
    }

    return {
        "cells": cells,
        "rows": fromTicks(rows, step)
    };
}

// Saved positions only settle downward, so a shrink or removal above leaves a hole; gravity pulls everything up into it.
function compact(taken) {
    const ordered = taken.slice().sort((a, b) => a.y - b.y || a.x - b.x);
    for (const cell of ordered) {
        let floor = 0;
        for (const other of ordered) {
            if (other.y + other.h <= cell.y && cell.x < other.x + other.w && other.x < cell.x + cell.w)
                floor = Math.max(floor, other.y + other.h);
        }
        cell.y = floor;
    }
}

function positioned(card) {
    return Number.isFinite(card.col) && Number.isFinite(card.row);
}

function blocker(taken, x, y, w, h) {
    return taken.find(c => x < c.x + c.w && c.x < x + w && y < c.y + c.h && c.y < y + h);
}

function settle(taken, x, y, w, h) {
    for (;;) {
        const block = blocker(taken, x, y, w, h);
        if (!block)
            return { x, y, w, h };
        y = block.y + block.h;
    }
}

// A free run starts at the left edge or just past a blocker, and opens at a bottom edge.
function firstFit(taken, steps, w, h) {
    const tops = [0, ...new Set(taken.map(c => c.y + c.h))].sort((a, b) => a - b);
    for (const y of tops) {
        let x = 0;
        while (x + w <= steps) {
            const block = blocker(taken, x, y, w, h);
            if (!block)
                return { x, y, w, h };
            x = block.x + block.w;
        }
    }
}

function packCards(cards, order, columns, width, gap, rowUnit, mirror, isAvailable, step = 1, gravity = false) {
    const packed = packCells(cards, order, columns, isAvailable, step, gravity);
    const layout = {
        "slots": [],
        "rows": packed.rows,
        "totalHeight": packed.rows > 0 ? packed.rows * rowUnit + (packed.rows - 1) * gap : 0,
        "columns": columns,
        "width": width,
        "colW": (width - gap * (columns - 1)) / columns,
        "rowUnit": rowUnit,
        "gap": gap,
        "step": step,
        "mirror": mirror
    };
    layout.slots = packed.cells.map(cell => cell ? Object.assign(slotRect(layout, cell.col, cell.row, cell.cols, cell.rows), cell) : null);
    return layout;
}

function slotRect(layout, col, row, cols, rows) {
    const px = col * (layout.colW + layout.gap);
    const pw = cols * layout.colW + (cols - 1) * layout.gap;
    return {
        "x": layout.mirror ? layout.width - px - pw : px,
        "y": row * (layout.rowUnit + layout.gap),
        "w": pw,
        "h": rows * layout.rowUnit + (rows - 1) * layout.gap
    };
}

// Rows held only by shrinkable slots drop to `unit`; a slot sharing any row with a full one keeps the full height.
function shrinkRows(layout, shrinkable, unit) {
    const step = layout.step;
    const bands = Math.round(layout.rows / step);
    if (bands === 0 || !shrinkable.some(flag => flag))
        return layout;
    const span = slot => [Math.round(slot.row / step), Math.round(slot.rows / step)];
    const holders = Array.from({
        "length": bands
    }, () => []);
    layout.slots.forEach((slot, i) => {
        if (!slot)
            return;
        const [first, count] = span(slot);
        for (let b = first; b < first + count; b++)
            holders[b].push(i);
    });
    const open = holders.map(indices => indices.every(i => shrinkable[i]));
    const shrinks = layout.slots.map((slot, i) => {
        if (!slot || !shrinkable[i])
            return false;
        const [first, count] = span(slot);
        return open.slice(first, first + count).every(flag => flag);
    });
    const fullBand = (layout.rowUnit + layout.gap) * step;
    const shortBand = (unit + layout.gap) * step;
    const heights = holders.map(indices => indices.length > 0 && indices.every(i => shrinks[i]) ? shortBand : fullBand);
    const tops = [0];
    for (const height of heights)
        tops.push(Math.round((tops[tops.length - 1] + height) * 1000) / 1000);
    const slots = layout.slots.map(slot => {
        if (!slot)
            return slot;
        const [first, count] = span(slot);
        const h = tops[first + count] - tops[first] - layout.gap;
        return Object.assign({}, slot, {
            "y": tops[first],
            "h": h
        });
    });
    return Object.assign({}, layout, {
        "slots": slots,
        "totalHeight": tops.pop() - layout.gap,
        "bandTops": tops
    });
}

// Opens a full-width band of `extent` at the cut under the slot at `index`, or under the last row when there is
// none, pushing every slot below the cut down by exactly that much. The extent carries the band's own gaps, so an
// animated extent moves the rows without a step at either end. The cut sits below any taller neighbour straddling
// the slot's bottom edge.
function insertBand(layout, index, extent) {
    if (extent <= 0)
        return layout;
    const slots = layout.slots;
    const anchor = slots[index] ?? null;
    let cut = anchor ? anchor.y + anchor.h : layout.totalHeight;
    for (let moved = true; moved && anchor; ) {
        moved = false;
        for (const slot of slots) {
            if (!slot || slot.y >= cut || slot.y + slot.h <= cut)
                continue;
            cut = slot.y + slot.h;
            moved = true;
        }
    }
    const shifted = slots.map(slot => slot && slot.y >= cut ? Object.assign({}, slot, {
            "y": slot.y + extent
        }) : slot);
    const below = slots.some(slot => slot && slot.y >= cut);
    return Object.assign({}, layout, {
        "slots": shifted,
        "bandY": cut,
        "bandExtent": extent,
        "totalHeight": (below ? layout.totalHeight : cut) + extent
    });
}

function rowAt(layout, y) {
    const pitch = (layout.rowUnit + layout.gap) * layout.step;
    const tops = layout.bandTops;
    if (!tops)
        return fromTicks(Math.round(y / pitch), layout.step);
    const end = layout.totalHeight + layout.gap;
    if (y >= end)
        return fromTicks(tops.length + Math.round((y - end) / pitch), layout.step);
    const edges = tops.concat([end]);
    let band = 0;
    edges.forEach((edge, b) => {
        if (Math.abs(y - edge) <= Math.abs(y - edges[band]))
            band = b;
    });
    return fromTicks(band, layout.step);
}

function cellAt(layout, x, y, cols, rows) {
    const px = layout.mirror ? layout.width - x - (cols * layout.colW + (cols - 1) * layout.gap) : x;
    const col = snap(px / (layout.colW + layout.gap), layout.step);
    return {
        "col": Math.max(0, Math.min(snap(layout.columns - cols, layout.step), col)),
        "row": Math.max(0, rowAt(layout, y))
    };
}

// With gravity, a tile dropped onto the stack it came from rises back toward the hole it left. So the drop tries
// the target row and the rows below it, packing each, and keeps the one that settles nearest the target.
function dropInto(items, cells, index, target, pack, step = 1) {
    const origin = cells[index];
    if (!origin || !target || !pack)
        return items;
    if (target.col < origin.col + origin.cols && origin.col < target.col + origin.cols && target.row < origin.row + origin.rows && origin.row < target.row + origin.rows)
        return items;
    const limit = cells.reduce((bottom, cell) => cell ? Math.max(bottom, cell.row + cell.rows) : bottom, 0) + origin.rows;
    let best = null;
    for (let tick = Math.round(target.row / step); tick <= Math.round(limit / step); tick++) {
        const row = fromTicks(tick, step);
        const trial = items.map((item, i) => i === index ? Object.assign({}, item, {
                "row": row
            }) : item);
        const landed = pack(trial)[index]?.row;
        if (landed === undefined)
            return items;
        const distance = Math.abs(landed - target.row);
        if (!best || distance < best.distance || (distance === best.distance && landed >= target.row))
            best = {
                "trial": trial,
                "distance": distance
            };
        if (landed >= target.row)
            break;
    }
    return best?.trial ?? items;
}

function placedItems(items, slots) {
    return items.map((item, i) => slots[i] ? Object.assign({}, item, {
            "col": slots[i].col,
            "row": slots[i].row
        }) : item);
}

// Eight columns reproduce the original two half-width pills in a 550 px popout.
function panelWidth(columns) {
    return 550 + (columns - 8) * 64;
}

function columnCap(screenWidth, margin = 32) {
    return Math.min(64, Math.max(4, (80 + Math.floor((screenWidth - margin - panelWidth(8)) * 10 / 64)) / 10));
}

function isSliderWidget(id) {
    return ["volumeSlider", "inputVolumeSlider", "brightnessSlider"].includes(id);
}

function canGroup(id) {
    return id !== "notificationCenter" && id !== "userProfile" && id !== "mediaPlayer" && id !== "quickTiles" && !isSliderWidget(id);
}

function resizeLimit(available, unit, gap) {
    return Math.max(0, Math.floor((available + gap) * 10 / (unit + gap)) / 10);
}

function size(widget, columns) {
    const media = widget.id === "mediaPlayer";
    const profile = widget.id === "userProfile";
    const notifications = widget.id === "notificationCenter";
    const minimum = notifications ? 4 : profile ? 3 : media || isSliderWidget(widget.id) ? 2 : 1;
    const width = widget.w ?? (widget.width ?? 50) * columns / 100;
    return {
        w: Math.min(columns, Math.max(minimum, snap(width))),
        h: Math.min(8, Math.max(notifications ? 3.5 : media ? 2 : 1, snap(widget.h ?? (notifications ? 5 : 1))))
    };
}

// Round cumulative percentage boundaries, so two halves of 7.9 use 4.0 + 3.9.
function sizedItems(widgets, columns) {
    let percent = 0;
    const ticks = Math.round(columns * 10);
    return widgets.map(widget => {
        const dimensions = size(widget, columns);
        if (widget.w == null) {
            const width = widget.width ?? 50;
            if (percent + width > 100)
                percent = 0;
            const start = Math.round(percent * ticks / 100);
            percent += width;
            const w = (Math.round(percent * ticks / 100) - start) / 10;
            dimensions.w = size({ id: widget.id, w }, columns).w;
        } else {
            percent = 0;
        }
        return Object.assign({}, widget, dimensions);
    });
}

function visibleIndices(widgets, editing, playing, notificationCount = 0) {
    const groups = new Set(widgets.filter(w => w.id === "quickTiles" && w.instanceId).map(w => w.instanceId));
    const indices = [];
    widgets.forEach((widget, i) => {
        if (widget.group && groups.has(widget.group) && canGroup(widget.id))
            return;
        if (!editing && widget.id === "notificationCenter" && widget.hideWhenEmpty && !notificationCount)
            return;
        if (editing || (widget.enabled !== false && (widget.id !== "mediaPlayer" || playing || widget.hideWhenIdle === false)))
            indices.push(i);
    });
    return indices;
}

function mergeLayout(widgets, indices, items, columns) {
    const result = widgets.slice();
    indices.forEach((saved, i) => {
        const item = items[i];
        result[saved] = Object.assign({}, item, { width: Math.round(item.w * 10) * 10 / columns });
    });
    return result;
}

// The drawer only borrows space from the viewport. Opening it must not change
// the saved column count, even when the screen is narrower than the profile.
function panelGeometry(available, requested, options, opened) {
    const space = Math.max(0, available);
    const minimum = panelWidth(4);
    const single = opened && space < minimum + 272;
    const drawer = !opened ? 0 : single ? Math.min(space, options.drawerWidth)
        : Math.min(options.drawerWidth, space - minimum);
    const room = single ? space : space - drawer;
    const cap = Math.min(options.maxColumns / 10, columnCap(room, 0));
    const floor = Math.min(cap, options.minColumns / 10);
    const columns = Math.max(floor, Math.min(cap, requested));
    const width = Math.min(room, panelWidth(columns));
    return { columns, floor, cap, drawer, single, total: single ? drawer : width + drawer };
}

function panelHeight(available, natural, options, defaultMin) {
    const min = options.minHeight ?? defaultMin;
    return Math.max(0, Math.min(available, options.maxHeight, Math.max(min, natural)));
}

// Size controls describe the panel with the temporary editor closed.
function panelLimits(width, height, options, defaultMin) {
    const cap = Math.round(columnCap(width, 0) * 10);
    const maximum = Math.max(0, Math.min(4320, Math.floor(height)));
    return {
        cap, maximum,
        minColumns: Math.min(cap, options.minColumns),
        maxColumns: Math.min(cap, options.maxColumns),
        minHeight: Math.min(options.minHeight ?? defaultMin, options.maxHeight, maximum),
        maxHeight: Math.min(options.maxHeight, maximum),
        drawerWidth: Math.max(272, Math.min(520, Math.floor(width)))
    };
}
