// Regression test for SettingsData loading issues
// Detects the three historical bugs:
// 1. Missing `id: root` in SettingsData singleton
// 2. Incorrect access to `Theme.themeReady` as boolean (should be `isThemeReady`)
// 3. Duplicate QML member declarations (property + signal with same name)

const fs = require('fs');
const path = require('path');

const REPO_ROOT = '/home/vinicius/Documents/MorriganShell';

function readFile(relPath) {
    return fs.readFileSync(path.join(REPO_ROOT, relPath), 'utf8');
}

let passed = 0;
let failed = 0;
const results = [];

function check(name, condition, details) {
    if (condition) {
        console.log(`  ✓ ${name}`);
        passed++;
        results.push({ name, status: 'PASS', details });
    } else {
        console.log(`  ✗ ${name}`);
        if (details) console.log(`    ${details}`);
        failed++;
        results.push({ name, status: 'FAIL', details });
    }
}

console.log('=== Settings Restoration Regression Tests ===\n');

// ============================================================
// Test 1: SettingsData has `id: root`
// ============================================================
console.log('1. SettingsData Singleton Structure:');
const sdata = readFile('quickshell/Common/SettingsData.qml');
check(
    'SettingsData has `id: root`',
    /Singleton\s*\{\s*id:\s*root\b/.test(sdata),
    'Missing `id: root` in Singleton declaration causes ReferenceError on `root` references'
);

// ============================================================
// Test 2: Theme readiness uses `isThemeReady` property
// ============================================================
console.log('\n2. Theme Readiness Check:');
check(
    'Theme.qml has `property bool isThemeReady`',
    /property bool isThemeReady\s*:/.test(readFile('quickshell/Common/Theme.qml')),
    'Missing boolean readiness property'
);
check(
    'Theme.qml sets `isThemeReady = true` in Component.onCompleted',
    /isThemeReady\s*=\s*true/.test(readFile('quickshell/Common/Theme.qml')),
    'Readiness property not set to true'
);
check(
    'Theme.qml preserves `signal themeReady` for existing consumers',
    /signal themeReady\b/.test(readFile('quickshell/Common/Theme.qml')),
    'Signal removed - may break existing consumers'
);
check(
    'SettingsData uses `Theme.isThemeReady` (not `themeReady`)',
    /Theme\.isThemeReady/.test(readFile('quickshell/Common/SettingsData.qml')),
    'SettingsData still uses signal as boolean'
);
check(
    'SettingsData does NOT use `Theme.themeReady` as boolean',
    !/Theme\.themeReady\b/.test(readFile('quickshell/Common/SettingsData.qml')),
    'Found `Theme.themeReady` used as boolean - should be `Theme.isThemeReady`'
);

// ============================================================
// Test 3: No duplicate property/signal declarations
// ============================================================
console.log('\n3. Duplicate Member Detection:');
const themeQml = readFile('quickshell/Common/Theme.qml');
const themeReadyPropertyCount = (themeQml.match(/property bool isThemeReady/g) || []).length;
const themeReadySignalCount = (themeQml.match(/signal themeReady\b/g) || []).length;
const themeReadyPropertyOldCount = (themeQml.match(/property bool themeReady\s*:/g) || []).length;

check(
    'Exactly one `isThemeReady` property',
    themeReadyPropertyCount === 1,
    `Found ${themeReadyPropertyCount} occurrences (expected 1)`
);
check(
    'Exactly one `themeReady` signal',
    themeReadySignalCount === 1,
    `Found ${themeReadySignalCount} occurrences (expected 1)`
);
check(
    'No legacy `property bool themeReady` (duplicate with signal)',
    themeReadyPropertyOldCount === 0,
    `Found ${themeReadyPropertyOldCount} legacy property declarations (should be 0)`
);

// ============================================================
// Test 4: SettingsData Internal References
// ============================================================
console.log('\n4. SettingsData Internal References:');
check(
    'Singleton has `id: root`',
    /Singleton\s*\{\s*id:\s*root\b/.test(sdata),
    'Missing `id: root` - causes ReferenceError on `root` references'
);
check(
    'No `root` references without `id: root`',
    !(!/Singleton\s*\{\s*id:\s*root\b/.test(sdata) && /\broot\./.test(sdata)),
    'Uses `root.` but missing `id: root`'
);

// ============================================================
// Test 5: Retry mechanism safety
// ============================================================
console.log('\n5. Retry Mechanism Safety:');
const applyStoredThemeMatch = readFile('quickshell/Common/SettingsData.qml').match(/function applyStoredTheme\(\)[\s\S]*?^    \}/m);
if (applyStoredThemeMatch) {
    const retryCode = applyStoredThemeMatch[0];
    check(
        'Retry loop has maximum attempt limit or failure handling',
        /maxRetries|retryCount|maxAttempts|attempt/.test(retryCode),
        'Retry loop has no maximum attempt limit - could run indefinitely if Theme fails to initialize'
    );
    check(
        'Retry uses Qt.callLater correctly',
        /Qt\.callLater\(retryApplyTheme\)/.test(retryCode),
        'Retry mechanism not using Qt.callLater correctly'
    );
}

// ============================================================
// Test 6: Settings file path resolution
// ============================================================
console.log('\n6. Settings File Path:');
check(
    'Settings file path uses StandardPaths.ConfigLocation',
    /StandardPaths\.writableLocation\(StandardPaths\.ConfigLocation\)/.test(sdata),
    'Settings file path not using StandardPaths.ConfigLocation'
);
check(
    'Settings file path includes DankMaterialShell',
    /DankMaterialShell\/settings\.json/.test(sdata),
    'Settings file path does not point to expected location'
);

// ============================================================
// Test 7: Critical settings domains present in Spec
// ============================================================
console.log('\n7. SettingsSpec Coverage (Key Domains):');
const specContent = readFile('quickshell/Common/settings/SettingsSpec.js');
const keySettings = [
    'currentThemeName', 'currentThemeCategory', 'frameMode', 'cornerRadius',
    'animationVariant', 'dockUseOverlayLayer', 'clockFormat',
    'showWorkspacePadding', 'workspacePaddingCount', 'workspaceSwitcherStyle',
    'notificationOverlayEnabled', 'osdAlwaysShowValue', 'osdPowerProfileEnabled',
    'widgetBackgroundColor', 'widgetColorMode', 'barConfigs',
    'desktopClockCustomColor', 'systemMonitorCustomColor'
];
for (const setting of keySettings) {
    check(
        `SPEC has ${setting}`,
        new RegExp(`${setting}\\s*:\\s*\\{`).test(specContent),
        `Key setting ${setting} missing from SPEC`
    );
}

// ============================================================
// Test 8: Color coercion for known color properties
// ============================================================
console.log('\n8. Color Coercion:');
const colorProps = [
    'widgetBackgroundCustomColor', 'blurBorderCustomColor', 'wallpaperBackgroundCustomColor',
    'm3ElevationCustomColor', 'desktopClockCustomColor', 'systemMonitorCustomColor',
    'frameColor', 'shadowCustomColor', 'lockScreenInactiveColor',
    'workspaceFocusedCustomColor', 'workspaceOccupiedCustomColor', 'workspaceUnfocusedCustomColor',
    'workspaceUrgentCustomColor', 'workspaceFocusedBorderCustomColor',
    'workspaceUnfocusedMonitorFocusedCustomColor', 'workspaceUnfocusedMonitorOccupiedCustomColor',
    'workspaceUnfocusedMonitorUnfocusedCustomColor', 'workspaceUnfocusedMonitorUrgentCustomColor',
    'workspaceUnfocusedMonitorBorderCustomColor', 'lockScreenInactiveColor'
];
for (const prop of colorProps) {
    const regex = new RegExp(`${prop}\\s*:\\s*\\{[^}]*coerce\\s*:\\s*Util\\.coerceColor`);
    check(
        `${prop} has coerce: Util.coerceColor`,
        regex.test(specContent),
        `${prop} missing color coercion`
    );
}

// ============================================================
// Test 9: BarConfigs widget object preservation
// ============================================================
console.log('\n9. BarConfigs Widget Format:');
check(
    '_normalizeBarConfigs preserves object format',
    /if \(w && typeof w === "object" && w\.id\)\s*return w/.test(sdata),
    '_normalizeBarConfigs does not preserve object format with extra properties'
);
check(
    'Lists.update handles object format',
    /var isObj = typeof order\[i\] !== "string"/.test(readFile('quickshell/Common/settings/Lists.qml')),
    'Lists.update does not handle object format'
);

// ============================================================
// Test 10: Idempotence - no premature saves during load
// ============================================================
console.log('\n10. Save Guards During Load:');
check(
    'saveSettings checks _loading flag',
    /if\s*\(_loading\s*\|\|\s*_parseError\s*\|\|\s*!_hasLoaded\)/.test(sdata),
    'saveSettings missing _loading guard'
);
check(
    'saveSettings checks _parseError flag',
    /if\s*\(_loading\s*\|\|\s*_parseError\s*\|\|\s*!_hasLoaded\)/.test(sdata),
    'saveSettings missing _parseError guard'
);
check(
    'saveSettings checks _hasLoaded flag',
    /if\s*\(_loading\s*\|\|\s*_parseError\s*\|\|\s*!_hasLoaded\)/.test(sdata),
    'saveSettings missing _hasLoaded guard'
);

// ============================================================
// Summary
// ============================================================
console.log('\n===========================================');
console.log(`Results: ${passed} passed, ${failed} failed`);
console.log('===========================================');

if (failed > 0) {
    console.log('\nFAILED TESTS:');
    results.filter(r => r.status === 'FAIL').forEach(r => {
        console.log(`  - ${r.name}: ${r.details}`);
    });
    process.exit(1);
} else {
    console.log('\nAll regression tests passed!');
    process.exit(0);
}