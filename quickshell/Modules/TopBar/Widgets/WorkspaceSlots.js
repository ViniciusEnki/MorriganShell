.pragma library

// Never allocate a delegate for every missing ID up to a sparse workspace like 9999.
// Preserve real entries, including named workspaces and duplicate numeric positions.
function padded(list, minimum, preserve, positionOf, placeholder) {
    const positions = new Map();
    const extra = [];
    let last = 0;
    for (const ws of list) {
        const pos = positionOf(ws);
        if (!Number.isSafeInteger(pos) || pos < 1 || positions.has(pos)) {
            extra.push(ws);
            continue;
        }
        positions.set(pos, ws);
        last = Math.max(last, pos);
    }
    if (!preserve) {
        const result = list.slice();
        while (result.length < minimum)
            result.push(placeholder(++last));
        return result;
    }
    const result = [];
    const limit = Math.min(last, Math.max(minimum, 10));
    for (let pos = 1; pos <= limit; pos++)
        result.push(positions.get(pos) ?? placeholder(pos));
    for (const [pos, ws] of positions) {
        if (pos > limit)
            result.push(ws);
    }
    result.push(...extra);
    for (let pos = last + 1; result.length < minimum; pos++)
        result.push(placeholder(pos));
    return result;
}
