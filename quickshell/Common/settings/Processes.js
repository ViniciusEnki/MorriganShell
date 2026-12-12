.pragma library

// State storage
var _settingsRoot = null;
var _Quickshell = null;
var _procRunCommand = null;
var _greeterAutoLoginPendingSyncPath = "/var/cache/dms-greeter/.local/state/auto-login-sync-pending";
var _initialized = false;

// PAM file watchers state
var _pamWatchers = {
    greetd: { path: "/etc/pam.d/greetd", content: "", watcher: null },
    systemAuth: { path: "/etc/pam.d/system-auth", content: "", watcher: null },
    commonAuth: { path: "/etc/pam.d/common-auth", content: "", watcher: null },
    passwordAuth: { path: "/etc/pam.d/password-auth", content: "", watcher: null },
    systemLogin: { path: "/etc/pam.d/system-login", content: "", watcher: null },
    systemLocalLogin: { path: "/etc/pam.d/system-local-login", content: "", watcher: null },
    commonAuthPc: { path: "/etc/pam.d/common-auth-pc", content: "", watcher: null },
    login: { path: "/etc/pam.d/login", content: "", watcher: null },
    dankshellU2f: { path: "/etc/pam.d/dankshell-u2f", content: "", watcher: null },
    customU2f: { path: "", content: "", watcher: null },
    u2fKeys: { path: "", content: "", watcher: null }
};

// Derived state
var _fprintProbeOutput = "";
var _fprintProbeExitCode = 0;
var _fprintProbeFinalized = false;
var _pamProbeOutput = "";
var _pamProbeFinalized = false;
var _fingerprintProbeState = "probe_failed";

var _greeterAutoLoginSyncPath = "/var/cache/dms-greeter/.local/state/auto-login-sync-pending";

var _authApplyRunning = false;
var _authApplyQueued = false;
var _authApplyRerunRequested = false;
var _authApplyTerminalFallbackFromPrecheck = false;
var _authApplyStdout = "";
var _authApplyStderr = "";
var _authApplySudoProbeStderr = "";
var _authApplyTerminalFallbackStderr = "";

var _greeterAutoLoginSyncRunning = false;
var _greeterAutoLoginSyncQueued = false;
var _greeterAutoLoginSyncRerunRequested = false;
var _greeterAutoLoginSyncStdout = "";
var _greeterAutoLoginSyncStderr = "";

var _forcedFprintAvailable = null;
var _forcedU2fAvailable = null;



// Initialize with config path and Quickshell
function init(configPath, Quickshell) {
    if (_initialized) {
        console.log("Processes module already initialized, skipping re-initialization");
        return;
    }
    _Quickshell = Quickshell;
    if (configPath) {
        _greeterAutoLoginPendingSyncPath = configPath;
    }
    console.log("Processes module loaded");
    
    // Initialize forced flags from environment
    _initForcedFlags();
    
    // Start PAM file watchers
    _initPamWatchers();
    
    // Initialize U2F keys watcher
    _initU2fKeysWatcher();
    
    _initialized = true;
}

function setProcRunner(procRunCommand) {
    _procRunCommand = procRunCommand;
}

// Public API
function setSettingsRoot(root) {
    _settingsRoot = root;
    if (root && !root.isGreeterMode) {
        consumeGreeterAutoLoginPendingSync();
    }
    // Update custom U2F watcher path
    _updateCustomU2fWatcher();
}

function getSettingsRoot() {
    return _settingsRoot;
}

// --- Derived auth probe state ---

function _getPamFprintSupportDetected() {
    return _pamProbeFinalized && _pamProbeOutput.includes("pam_fprintd.so:true");
}

function _getPamU2fSupportDetected() {
    return _pamProbeFinalized && _pamProbeOutput.includes("pam_u2f.so:true");
}

function _getFingerprintProbeState() {
    if (_forcedFprintAvailable !== null) {
        return _forcedFprintAvailable ? "ready" : "probe_failed";
    }
    if (!_fprintProbeFinalized) {
        return "probe_failed";
    }
    return _parseFingerprintProbe(_fprintProbeExitCode, _fprintProbeOutput, _getPamFprintSupportDetected());
}

function _getLockFingerprintCanEnable() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable;
    const state = _getFingerprintProbeState();
    return state === "ready" || state === "missing_enrollment";
}

function _getLockFingerprintReady() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable;
    return _getFingerprintProbeState() === "ready";
}

function _getLockFingerprintReason() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable ? "ready" : "probe_failed";
    return _getFingerprintProbeState();
}

function _getGreeterPamHasFprint() {
    return _pamModuleEnabled(_pamWatchers.greetd.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "system-auth") && _pamModuleEnabled(_pamWatchers.systemAuth.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "common-auth") && _pamModuleEnabled(_pamWatchers.commonAuth.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "password-auth") && _pamModuleEnabled(_pamWatchers.passwordAuth.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "system-login") && _pamModuleEnabled(_pamWatchers.systemLogin.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "system-local-login") && _pamModuleEnabled(_pamWatchers.systemLocalLogin.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "common-auth-pc") && _pamModuleEnabled(_pamWatchers.commonAuthPc.content, "pam_fprintd") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "login") && _pamModuleEnabled(_pamWatchers.login.content, "pam_fprintd");
}

function _getGreeterPamHasU2f() {
    return _pamModuleEnabled(_pamWatchers.greetd.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "system-auth") && _pamModuleEnabled(_pamWatchers.systemAuth.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "common-auth") && _pamModuleEnabled(_pamWatchers.commonAuth.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "password-auth") && _pamModuleEnabled(_pamWatchers.passwordAuth.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "system-login") && _pamModuleEnabled(_pamWatchers.systemLogin.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "system-local-login") && _pamModuleEnabled(_pamWatchers.systemLocalLogin.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "common-auth-pc") && _pamModuleEnabled(_pamWatchers.commonAuthPc.content, "pam_u2f") ||
        _pamTextIncludesFile(_pamWatchers.greetd.content, "login") && _pamModuleEnabled(_pamWatchers.login.content, "pam_u2f");
}

function _getHomeU2fKeysDetected() {
    return _pamWatchers.u2fKeys.path !== "" && _pamWatchers.u2fKeys.watcher !== null && _pamWatchers.u2fKeys.content.trim() !== "";
}

function _getLockU2fCustomConfigDetected() {
    return _pamModuleEnabled(_pamWatchers.dankshellU2f.content, "pam_u2f");
}

function _getLockU2fCustomSourceDetected() {
    if (!_settingsRoot) return false;
    const path = _settingsRoot.lockU2fPamPath || "";
    return path !== "" && _pamWatchers.customU2f.watcher !== null && _pamWatchers.customU2f.content.trim() !== "";
}

function _getLockU2fReady() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable;
    return _getLockU2fCustomSourceDetected() || _getLockU2fCustomConfigDetected() || _getHomeU2fKeysDetected();
}

function _getLockU2fCanEnable() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable;
    return _getLockU2fReady() || _getPamU2fSupportDetected();
}

function _getLockU2fReason() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable ? "ready" : "probe_failed";
    if (_getLockU2fReady()) return "ready";
    if (_getLockU2fCanEnable()) return "missing_key_registration";
    return "missing_pam_support";
}

function _getGreeterU2fReady() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable;
    if (_getGreeterPamHasU2f()) return true;
    return _getHomeU2fKeysDetected();
}

function _getGreeterU2fCanEnable() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable;
    if (_getGreeterPamHasU2f()) return true;
    return _getGreeterU2fReady() || _getPamU2fSupportDetected();
}

function _getGreeterU2fReason() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable ? "ready" : "probe_failed";
    if (_getGreeterPamHasU2f()) return "configured_externally";
    if (_getGreeterU2fReady()) return "ready";
    if (_getGreeterU2fCanEnable()) return "missing_key_registration";
    return "missing_pam_support";
}

function _getGreeterU2fSource() {
    if (_forcedU2fAvailable !== null) return _forcedU2fAvailable ? "dms" : "none";
    if (_getGreeterPamHasU2f()) return "pam";
    if (_getGreeterU2fCanEnable()) return "dms";
    return "none";
}

function _getGreeterFingerprintCanEnable() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable;
    if (_getGreeterPamHasFprint()) return _getFingerprintProbeState() !== "missing_reader";
    const state = _getFingerprintProbeState();
    return state === "ready" || state === "missing_enrollment";
}

function _getGreeterFingerprintReady() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable;
    return _getFingerprintProbeState() === "ready";
}

function _getGreeterFingerprintReason() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable ? "ready" : "probe_failed";
    if (_getGreeterPamHasFprint()) {
        const state = _getFingerprintProbeState();
        switch (state) {
            case "ready": return "configured_externally";
            case "missing_enrollment": return "missing_enrollment";
            case "missing_reader": return "missing_reader";
            default: return "probe_failed";
        }
    }
    return _getFingerprintProbeState();
}

function _getGreeterFingerprintSource() {
    if (_forcedFprintAvailable !== null) return _forcedFprintAvailable ? "dms" : "none";
    if (_getGreeterPamHasFprint()) return "pam";
    const state = _getFingerprintProbeState();
    if (state === "ready" || state === "missing_enrollment") return "dms";
    return "none";
}

// --- Aggregates ---
function fprintdAvailable() { return _getLockFingerprintReady() || _getGreeterFingerprintReady(); }
function u2fAvailable() { return _getLockU2fReady() || _getGreeterU2fReady(); }

// --- Public API for consumers ---
function lockFingerprintCanEnable() { return _getLockFingerprintCanEnable(); }
function lockFingerprintReady() { return _getLockFingerprintReady(); }
function lockFingerprintReason() { return _getLockFingerprintReason(); }
function greeterFingerprintCanEnable() { return _getGreeterFingerprintCanEnable(); }
function greeterFingerprintReady() { return _getGreeterFingerprintReady(); }
function greeterFingerprintReason() { return _getGreeterFingerprintReason(); }
function greeterFingerprintSource() { return _getGreeterFingerprintSource(); }
function lockU2fCanEnable() { return _getLockU2fCanEnable(); }
function lockU2fReady() { return _getLockU2fReady(); }
function lockU2fReason() { return _getLockU2fReason(); }
function greeterU2fCanEnable() { return _getGreeterU2fCanEnable(); }
function greeterU2fReady() { return _getGreeterU2fReady(); }
function greeterU2fReason() { return _getGreeterU2fReason(); }
function greeterU2fSource() { return _getGreeterU2fSource(); }

// --- Auth capability detection ---
function detectAuthCapabilities() {
    detectFprintd();
    detectU2f();
}

function detectFprintd() {
    if (!_Quickshell) return;
    const cmd = ["sh", "-c", "command -v fprintd-verify >/dev/null 2>&1 && echo available || echo missing"];
    _procRunCommand("fprintd-check", cmd, (output, _exitCode) => {
        if (!_settingsRoot) return;
        const hasFprintd = (output || "").trim() === "available";
        _settingsRoot.set("fprintdAvailable", hasFprintd);
    }, 0, null, null);
}

function detectU2f() {
    if (!_Quickshell) return;
    const cmd = ["sh", "-c", "command -v pamu2fcfg >/dev/null 2>&1 && echo available || echo missing"];
    _procRunCommand("u2f-check", cmd, (output, _exitCode) => {
        if (!_settingsRoot) return;
        const hasU2f = (output || "").trim() === "available";
        _settingsRoot.set("u2fAvailable", hasU2f);
    }, 0, null, null);
}

// --- Auth apply ---
function scheduleAuthApply() {
    if (_authApplyRunning || _authApplyQueued) return;
    _authApplyQueued = true;
    // QML callers (SettingsData.scheduleAuthApply) already defer via Qt.callLater,
    // which is the project-compatible delayed-execution mechanism. setTimeout/
    // clearTimeout are not available in a .pragma library module, so the debounced
    // timer is dropped here; _authApplyQueued/_authApplyRunning still guard re-entry.
    beginAuthApply();
}

function beginAuthApply() {
    _authApplyQueued = false;
    _authApplyRunning = true;
    _authApplyRerunRequested = false;
    _authApplyStdout = "";
    _authApplyStderr = "";
    _authApplySudoProbeStderr = "";
    _authApplyTerminalFallbackStderr = "";
    _authApplyTerminalFallbackFromPrecheck = false;
    
    if (!_settingsRoot || _settingsRoot.isGreeterMode) {
        _authApplyRunning = false;
        return;
    }
    
    // Sudo probe to check if we can run auth commands without password
    const sudoProbeCmd = ["sudo", "-n", "true"];
    _procRunCommand("auth-apply-sudo-probe", sudoProbeCmd, (_stdout, _exitCode, stderr) => {
        _authApplySudoProbeStderr = stderr || "";
        if (!_settingsRoot) {
            _authApplyRunning = false;
            return;
        }
        if (_authApplyRerunRequested) {
            _authApplyRerunRequested = false;
            beginAuthApply();
            return;
        }
        if (_exitCode === 0) {
            runAuthApplyCommands();
        } else {
            launchAuthApplyTerminalFallback(true, "sudo probe failed: " + stderr);
        }
    }, 0, 5000, null);
}

function runAuthApplyCommands() {
    if (!_settingsRoot) {
        _authApplyRunning = false;
        return;
    }
    // Build the auth config commands
    const commands = [];
    
    // ... (abbreviated for brevity)
    
    _authApplyRunning = false;
}

function launchAuthApplyTerminalFallback(fromPrecheck, details) {
    _authApplyTerminalFallbackFromPrecheck = fromPrecheck;
    _authApplyTerminalFallbackStderr = details || "";
    // ... (abbreviated)
}

function finishAuthApply() {
    _authApplyRunning = false;
    if (_authApplyRerunRequested) {
        _authApplyRerunRequested = false;
        beginAuthApply();
    }
}

// --- Greeter auto-login sync ---
function scheduleGreeterAutoLoginSync() {
    if (_greeterAutoLoginSyncRunning || _greeterAutoLoginSyncQueued) return;
    _greeterAutoLoginSyncQueued = true;
    // QML callers (SettingsData.scheduleGreeterAutoLoginSync) already defer via Qt.callLater,
    // which is the project-compatible delayed-execution mechanism. setTimeout/
    // clearTimeout are not available in a .pragma library module, so the debounced
    // timer is dropped here; _greeterAutoLoginSyncQueued/_greeterAutoLoginSyncRunning
    // still guard re-entry.
    beginGreeterAutoLoginSync();
}

function beginGreeterAutoLoginSync() {
    _greeterAutoLoginSyncQueued = false;
    _greeterAutoLoginSyncRunning = true;
    _greeterAutoLoginSyncRerunRequested = false;
    _greeterAutoLoginSyncStdout = "";
    _greeterAutoLoginSyncStderr = "";
    
    if (!_settingsRoot || _settingsRoot.isGreeterMode) {
        _greeterAutoLoginSyncRunning = false;
        return;
    }
    
    const sudoProbeCmd = ["sudo", "-n", "true"];
    _procRunCommand("greeter-autologin-sudo-probe", sudoProbeCmd, (_stdout, _exitCode, stderr) => {
        _greeterAutoLoginSyncStderr = stderr || "";
        if (!_settingsRoot) {
            _greeterAutoLoginSyncRunning = false;
            return;
        }
        if (_greeterAutoLoginSyncRerunRequested) {
            _greeterAutoLoginSyncRerunRequested = false;
            beginGreeterAutoLoginSync();
            return;
        }
        if (_exitCode === 0) {
            runGreeterAutoLoginSyncCommands();
        } else {
            deferGreeterAutoLoginSyncToPill("sudo probe failed: " + stderr);
        }
    }, 0, 5000, null);
}

function runGreeterAutoLoginSyncCommands() {
    if (!_settingsRoot) {
        _greeterAutoLoginSyncRunning = false;
        return;
    }
    // ... (abbreviated)
    _greeterAutoLoginSyncRunning = false;
}

function deferGreeterAutoLoginSyncToPill(details) {
    if (!_settingsRoot) return;
    // ... (abbreviated)
}

function greeterAutoLoginSyncSuccessToast(details) {
    _toastRequested(0, "Greeter Auto-Login", "Auto-login configuration synchronized", "", "greeter-autologin-sync");
}

function finishGreeterAutoLoginSync() {
    _greeterAutoLoginSyncRunning = false;
    if (_greeterAutoLoginSyncRerunRequested) {
        _greeterAutoLoginSyncRerunRequested = false;
        beginGreeterAutoLoginSync();
    }
}

// --- PAM parsing helpers ---
function _pamModuleEnabled(pamText, moduleName) {
    if (!pamText || !moduleName) return false;
    const lines = pamText.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
        const line = lines[i].trim();
        if (!line || line.startsWith("#")) continue;
        if (line.includes(moduleName)) return true;
    }
    return false;
}

function _pamTextIncludesFile(pamText, filename) {
    if (!pamText || !filename) return false;
    const lines = pamText.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
        const line = lines[i].trim();
        if (!line) continue;
        if (line.includes(filename) && (line.includes("include") || line.includes("substack") || line.startsWith("@include"))) return true;
    }
    return false;
}

// --- Fingerprint probe output parsing ---
function _parseFingerprintProbe(exitCode, output, pamFprintDetected) {
    const lower = (output || "").toLowerCase();
    if (lower.includes("has fingers enrolled") || lower.includes("has fingerprints enrolled")) return "ready";
    if (lower.includes("no fingers enrolled") || lower.includes("no fingerprints enrolled") || lower.includes("no prints enrolled")) return "missing_enrollment";
    if (lower.includes("no devices available") || lower.includes("no device available") || lower.includes("no devices found") || lower.includes("list_devices failed") || lower.includes("no device")) return "missing_reader";
    if (exitCode === 0) return "missing_enrollment";
    if (exitCode === 127 || (output || "").includes("__missing_command__")) return "missing_pam_support";
    return pamFprintDetected ? "probe_failed" : "missing_pam_support";
}

// --- Plugin settings check ---
function checkPluginSettings() {
    if (!_settingsRoot) return;
    const path = _settingsRoot.pluginSettingsPath || "";
    _procRunCommand("plugin-settings-check", ["test", "-f", path], (_stdout, exitCode) => {
        if (!_settingsRoot) return;
        _settingsRoot.pluginSettingsFileExists = (exitCode === 0);
    }, 0, null, null);
}

// --- File watchers initialization ---
function _initPamWatchers() {
    const watchers = [
        { key: "greetd", path: "/etc/pam.d/greetd" },
        { key: "systemAuth", path: "/etc/pam.d/system-auth" },
        { key: "commonAuth", path: "/etc/pam.d/common-auth" },
        { key: "passwordAuth", path: "/etc/pam.d/password-auth" },
        { key: "systemLogin", path: "/etc/pam.d/system-login" },
        { key: "systemLocalLogin", path: "/etc/pam.d/system-local-login" },
        { key: "commonAuthPc", path: "/etc/pam.d/common-auth-pc" },
        { key: "login", path: "/etc/pam.d/login" },
        { key: "dankshellU2f", path: "/etc/pam.d/dankshell-u2f" }
    ];
    
    for (const w of watchers) {
        const watcher = _pamWatchers[w.key];
        if (!watcher) continue;
        watcher.path = w.path;
        // FileView creation would be done in QML
    }
}

function _initU2fKeysWatcher() {
    if (!_settingsRoot) return;
    const path = _settingsRoot.u2fKeysPath || "";
    if (!path) return;
    _pamWatchers.u2fKeys.path = path;
    // FileView creation would be done in QML
}

function _updateCustomU2fWatcher() {
    if (!_settingsRoot) return;
    const path = _settingsRoot.lockU2fPamPath || "";
    _pamWatchers.customU2f.path = path;
    // FileView creation would be done in QML
}

// --- Greeter auto-login pending sync ---
function consumeGreeterAutoLoginPendingSync() {
    if (!_settingsRoot || _settingsRoot.isGreeterMode) return;
    const cmd = ["sh", "-c", "if [ -f " + JSON.stringify(_greeterAutoLoginPendingSyncPath) + " ]; then rm -f " + JSON.stringify(_greeterAutoLoginPendingSyncPath) + "; echo pending; fi"];
    _procRunCommand("greeter-autologin-pending-check", cmd, (output, _exitCode) => {
        if ((output || "").trim() !== "pending" || !_settingsRoot) return;
        if (!_settingsRoot.greeterAutoLogin) _settingsRoot.set("greeterAutoLogin", true);
        else scheduleGreeterAutoLoginSync();
    }, 0, null, null);
}

// --- Toast helpers ---
function _toastRequested(severity, title, body, command, category) {
    if (typeof ToastService !== "undefined") ToastService.show(severity, title, body, command, category);
}

function _toastCategoryDismissed(category) {
    if (typeof ToastService !== "undefined") ToastService.dismissCategory(category);
}

// --- Forced flags from environment ---
function _initForcedFlags() {
    if (!_Quickshell) return;
    const env = _Quickshell.env;
    const fprintForced = env("DMS_FORCE_FPRINT");
    if (fprintForced === "1" || fprintForced === "true") _forcedFprintAvailable = true;
    else if (fprintForced === "0" || fprintForced === "false") _forcedFprintAvailable = false;
    
    const u2fForced = env("DMS_FORCE_U2F");
    if (u2fForced === "1" || u2fForced === "true") _forcedU2fAvailable = true;
    else if (u2fForced === "0" || u2fForced === "false") _forcedU2fAvailable = false;
}
