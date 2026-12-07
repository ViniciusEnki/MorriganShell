.pragma library

function stableStringify(value) {
    if (value === null || typeof value !== "object")
        return JSON.stringify(value);
    if (Array.isArray(value))
        return "[" + value.map(stableStringify).join(",") + "]";
    return "{" + Object.keys(value).sort().map(function (k) {
        return JSON.stringify(k) + ":" + stableStringify(value[k]);
    }).join(",") + "}";
}

function isDefault(value, def) {
    return stableStringify(value) === stableStringify(def);
}

function cloneDef(def) {
    if (def === null || typeof def !== "object")
        return def;
    return JSON.parse(JSON.stringify(def));
}

function stripDefaults(obj, SPEC) {
    for (var k in SPEC) {
        if (!(k in obj))
            continue;
        if (isDefault(obj[k], SPEC[k].def))
            delete obj[k];
    }
}

// Coerce Qt color objects to hex strings
function coerceColor(v) {
    if (v === undefined || v === null) return undefined;
    // Already a string (hex or named color)
    if (typeof v === "string") return v;
    // Qt color object with r,g,b,a properties
    if (typeof v === "object" && v.r !== undefined && v.g !== undefined && v.b !== undefined) {
        const r = Math.round((v.r || 0) * 255);
        const g = Math.round((v.g || 0) * 255);
        const b = Math.round((v.b || 0) * 255);
        const a = v.a !== undefined ? Math.round((v.a || 1) * 255) : 255;
        return a === 255
            ? "#" + [r, g, b].map(x => x.toString(16).padStart(2, "0")).join("")
            : "#" + [r, g, b, a].map(x => x.toString(16).padStart(2, "0")).join("");
    }
    return undefined; // Invalid color, keep current value
}
