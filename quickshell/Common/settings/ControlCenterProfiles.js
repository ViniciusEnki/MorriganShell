.pragma library
.import "./SettingsSpec.js" as Spec

function isLayout(key) {
    return key === "controlCenterWidgets" || key === "controlCenterColumns";
}

// Column bounds use tenths, matching the editor's integer slider steps.
// An unset minimum height follows the host (popout or Island).
const optionRanges = {
    minColumns: [40, 640, 40], maxColumns: [40, 640, 640],
    minHeight: [220, 4320], maxHeight: [220, 4320, 4320],
    drawerWidth: [272, 520, 352], rowHeight: [60, 120, 60],
    sliderHeight: [36, 60, 36], compactWidth: [132, 260, 158],
    wheelStep: [10, 200, 60], textSpeed: [10, 120, 32],
    textGap: [4, 100, 24], textDelay: [0, 5000, 1000]
};
const switches = ["showScrollbar", "showEditorScrollbar", "showDetailScrollbar",
    "scrollLabels", "scrollMedia", "animateGrid", "compactSliders", "resizeHandles"];
const defaults = {drawerSide: "auto"};
for (const key of Object.keys(optionRanges))
    defaults[key] = optionRanges[key][2];
for (const key of switches)
    defaults[key] = true;

function validOptions(options) {
    if (!options || typeof options !== "object" || Array.isArray(options))
        return false;
    for (const key of Object.keys(options)) {
        const value = options[key];
        if (key === "drawerSide") {
            if (!["auto", "left", "right"].includes(value)) return false;
            continue;
        }
        if (switches.includes(key)) {
            if (typeof value !== "boolean") return false;
            continue;
        }
        const range = optionRanges[key];
        if (!Array.isArray(range) || !Number.isInteger(value) || value < range[0] || value > range[1])
            return false;
    }
    const merged = Object.assign({}, defaults, options);
    return merged.minColumns <= merged.maxColumns && (merged.minHeight ?? 220) <= merged.maxHeight;
}

function makeProfile(name, source = {}) {
    return {
        name,
        controlCenterWidgets: source.controlCenterWidgets ?? Spec.SPEC.controlCenterWidgets.def,
        controlCenterColumns: source.controlCenterColumns ?? Spec.SPEC.controlCenterColumns.def,
        options: source.options ?? {},
        appearance: source.appearance ?? {sync: true}
    };
}

function validAppearance(style) {
    if (!style || Array.isArray(style) || typeof style.sync !== "boolean")
        return false;
    const ranges = {padding: [6, 24], gap: [4, 16], radius: [0, 28], outerRadius: [0, 48], innerRadius: [0, 28], innerPadding: [0, 20], innerGap: [0, 20], borderWidth: [1, 8], borderOpacity: [0, 100], opacity: [0, 100], widgetOpacity: [20, 100], drawerOpacity: [20, 100]};
    return Object.keys(style).every(key => {
        const value = style[key];
        if (["sync", "showBackground", "blur", "showBorder", "shadow"].includes(key)) return typeof value === "boolean";
        if (key === "accent") return valid("controlCenterTileColorMode", value);
        if (key === "background") return ["auto", "surface", "surfaceContainer", "surfaceContainerHigh", "primaryContainer"].includes(value);
        const range = ranges[key];
        return Array.isArray(range) && Number.isInteger(value) && value >= range[0] && value <= range[1];
    });
}

function validate(data) {
    if (!Array.isArray(data.profiles) || !Number.isInteger(data.activeProfile) || !data.profiles[data.activeProfile])
        throw new Error("Invalid active profile");
    const seen = new Set();
    for (const p of data.profiles) {
        if (typeof p?.name !== "string" || !p.name.trim() || seen.has(p.name)
                || ("options" in p && !validOptions(p.options))
                || !valid("controlCenterWidgets", p.controlCenterWidgets)
                || !valid("controlCenterColumns", p.controlCenterColumns) || !validAppearance(p.appearance))
            throw new Error("Invalid profile");
        seen.add(p.name);
    }
    for (const key of Object.keys(data)) {
        if (key !== "profiles" && key !== "activeProfile" && (isLayout(key) || !valid(key, data[key])))
            throw new Error("Invalid setting: " + key);
    }
}

function valid(key, value) {
    switch (key) {
    case "controlCenterWidgets":
        return Array.isArray(value) && value.every(w => w && typeof w.id === "string" && w.id.length > 0
            && ["w", "h", "width", "row", "col"].every(k => !(k in w) || Number.isFinite(w[k]) && w[k] >= 0));
    case "controlCenterColumns":
        return Number.isFinite(value) && Number.isInteger(value * 10) && value >= 4 && value <= 64;
    case "controlCenterTileColorMode":
        return ["primary", "primaryContainer", "surfaceVariant", "secondary"].includes(value);
    default:
        return Spec.isControlCenterKey(key) && typeof value === "boolean";
    }
}

// Import into an independent object. A rejected file must remain untouched.
function decode(source, missing) {
    if (!source || typeof source !== "object" || Array.isArray(source))
        throw new Error("Invalid control center configuration");
    const data = Object.assign({}, source);
    const version = missing ? 0 : data.configVersion;
    if (!missing && ![1, 2, 3].includes(version))
        throw new Error("Unsupported configVersion");
    delete data.configVersion;
    if (version < 3) {
        for (const key of Object.keys(data)) {
            if (!valid(key, data[key]))
                throw new Error("Invalid setting: " + key);
        }
        if (version < 2)
            data.controlCenterWidgets = Spec.migrateControlCenterWidgets(data.controlCenterWidgets, missing);
        data.activeProfile = 0;
        data.profiles = [makeProfile("Default", data)];
        delete data.controlCenterWidgets;
        delete data.controlCenterColumns;
    }
    validate(data);
    return data;
}
