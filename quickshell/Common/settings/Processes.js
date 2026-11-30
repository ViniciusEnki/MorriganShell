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

// Timer IDs
var _authApplyDebounceTimer = null;
var _greeterAutoLoginSyncDebounceTimer = null;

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

// --- PAM parsing helpers ---
function _stripPamComment(line) {
    if (!line) return "";
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) return "";
    const hashIdx = trimmed.indexOf("#");
    if (hashIdx >= 0) return trimmed.substring(0, hashIdx).trim();
    return trimmed;
}

function _pamModuleEnabled(pamText, moduleName) {
    if (!pamText || !moduleName) return false;
    const lines = pamText.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
        const line = _stripPamComment(lines[i]);
        if (!line) continue;
        if (line.includes(moduleName)) return true;
    }
    return false;
}

function _pamTextIncludesFile(pamText, filename) {
    if (!pamText || !filename) return false;
    const lines = pamText.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
        const line = _stripPamComment(lines[i]);
        if (!line) continue;
        if (line.includes(filename) && (line.includes("include") || line.includes("substack") || line.startsWith("@include"))) return true;
    }
    return false;
}

function _getPamU2fSupportDetected() {
    return _pamProbeFinalized && _pamProbeOutput.includes("pam_u2f.so:true");
}

function _getPamFprintSupportDetected() {
    return _pamProbeFinalized && _pamProbeOutput.includes("pam_fprintd.so:true");
}

// --- Fingerprint probe output parsing ---
function _hasEnrolledFingerprintOutput(output) {
    const lower = (output || "").toLowerCase();
    if (lower.includes("has fingers enrolled") || lower.includes("has fingerprints enrolled")) return true;
    const lines = lower.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
        const trimmed = lines[i].trim();
        if (trimmed.startsWith("finger:")) return true;
        if (trimmed.startsWith("- ") && trimmed.includes("finger")) return true;
    }
    return false;
}

function _hasMissingFingerprintEnrollmentOutput(output) {
    const lower = (output || "").toLowerCase();
    return lower.includes("no fingers enrolled") || lower.includes("no fingerprints enrolled") || lower.includes("no prints enrolled");
}

function _hasMissingFingerprintReaderOutput(output) {
    const lower = (output || "").toLowerCase();
    return lower.includes("no devices available") || lower.includes("no device available") || lower.includes("no devices found") || lower.includes("list_devices failed") || lower.includes("no device");
}

function _parseFingerprintProbe(exitCode, output, pamFprintDetected) {
    if (_hasEnrolledFingerprintOutput(output)) return "ready";
    if (_hasMissingFingerprintEnrollmentOutput(output)) return "missing_enrollment";
    if (_hasMissingFingerprintReaderOutput(output)) return "missing_reader";
    if (exitCode === 0) return "missing_enrollment";
    if (exitCode === 127 || (output || "").includes("__missing_command__")) return "missing_pam_support";
    return pamFprintDetected ? "probe_failed" : "missing_pam_support";
}

function _getFingerprintProbeState() {
    return _fingerprintProbeState;
}

// --- Forced flags from environment ---
function _envFlag(name) {
    const value = (_Quickshell.env(name) || "").trim().toLowerCase();
    if (value === "1" || value === "true" || value === "yes" || value === "on") return true;
    if (value === "0" || value === "false" || value === "no" || value === "off") return false;
    return null;
}

function _initForcedFlags() {
    _forcedFprintAvailable = _envFlag("DMS_FORCE_FPRINT_AVAILABLE");
    _forcedU2fAvailable = _envFlag("DMS_FORCE_U2F_AVAILABLE");
}

// --- Auth capability detection ---
function detectAuthCapabilities() {
    // Reload U2F watchers
    if (_pamWatchers.dankshellU2f.watcher) _pamWatchers.dankshellU2f.watcher.reload();
    if (_pamWatchers.u2fKeys.watcher) _pamWatchers.u2fKeys.watcher.reload();

    if (_forcedFprintAvailable === null) {
        _fprintProbeFinalized = false;
        const cmd = ["sh", "-c", "if command -v fprintd-list >/dev/null 2>&1; then fprintd-list \"${USER:-$(id -un)}\" 2>&1; else printf '__missing_command__\\n'; exit 127; fi"];
        _procRunCommand("fprint-probe", cmd, (output, exitCode) => {
            _fprintProbeOutput = output || "";
            _fprintProbeExitCode = exitCode;
            _fprintProbeFinalized = true;
            _fingerprintProbeState = _parseFingerprintProbe(exitCode, _fprintProbeOutput, _getPamFprintSupportDetected());
        }, 0, null, null);
    }

    _pamProbeFinalized = false;
    const pamCmd = ["sh", "-c", "for module in pam_fprintd.so pam_u2f.so; do found=false; for dir in /usr/lib64/security /usr/lib/security /lib/security /lib/x86_64-linux-gnu/security /usr/lib/x86_64-linux-gnu/security /usr/lib/aarch64-linux-gnu/security /run/current-system/sw/lib/security; do if [ -f \"$dir/$module\" ]; then found=true; break; fi; done; printf '%s:%s\\n' \"$module\" \"$found\"; done"];
    _procRunCommand("pam-probe", pamCmd, (output, _exitCode) => {
            _pamProbeOutput = output || "";
            _pamProbeFinalized = true;
            _fingerprintProbeState = _parseFingerprintProbe(_fprintProbeExitCode, _fprintProbeOutput, _getPamFprintSupportDetected());
        }, 0, null, null);
}

function detectFprintd() { detectAuthCapabilities(); }
function detectU2f() { detectAuthCapabilities(); }

// --- Auth apply pipeline ---
function _getAuthApplyRunning() { return _authApplyRunning; }
function _getAuthApplyQueued() { return _authApplyQueued; }
function _getAuthApplyRerunRequested() { return _authApplyRerunRequested; }

function scheduleAuthApply() {
    if (!_settingsRoot || _settingsRoot.isGreeterMode) return;
    _authApplyQueued = true;
    if (_authApplyRunning) {
        _authApplyRerunRequested = true;
        return;
    }
    _startAuthApplyDebounce();
}

function _startAuthApplyDebounce() {
    if (_authApplyDebounceTimer) clearTimeout(_authApplyDebounceTimer);
    _authApplyDebounceTimer = setTimeout(_beginAuthApply, 300);
}

function _beginAuthApply() {
    if (!_authApplyQueued || _authApplyRunning || !_settingsRoot || _settingsRoot.isGreeterMode) return;
    _authApplyQueued = false;
    _authApplyRerunRequested = false;
    _authApplyStdout = "";
    _authApplyStderr = "";
    _authApplySudoProbeStderr = "";
    _authApplyTerminalFallbackStderr = "";
    _authApplyTerminalFallbackFromPrecheck = false;
    _authApplyRunning = true;
    _runAuthApplySudoProbe();
}

function _runAuthApplySudoProbe() {
    _procRunCommand("auth-apply-sudo-probe", ["sudo", "-n", "true"], function(_stdout, _exitCode, stderr) {
        _authApplySudoProbeStderr = stderr || "";
        if (_exitCode === 0) {
            _toastRequested(0, I18n.tr("Applying authentication changes..."), "", "", "auth-sync");
            _runAuthApplyProcess();
        } else {
            _launchAuthApplyTerminalFallback(true, stderr);
        }
    }, 0, null, null);
}

function _runAuthApplyProcess() {
    _procRunCommand("auth-apply", ["dms", "auth", "sync", "--yes"], function(stdout, _exitCode, stderr) {
        _authApplyStdout = stdout || "";
        _authApplyStderr = stderr || "";
        if (_exitCode === 0) {
            let details = _authApplyStdout.trim();
            if (stderr && stderr.trim() !== "") details = details !== "" ? details + "\n\nstderr:\n" + stderr : "stderr:\n" + stderr;
            _toastRequested(0, I18n.tr("Authentication changes applied"), details, "", "auth-sync");
            detectAuthCapabilities();
            _finishAuthApply();
        } else {
            let details = "";
            if (_authApplyStdout.trim() !== "") details = _authApplyStdout.trim();
            if (stderr && stderr.trim() !== "") details = details !== "" ? details + "\n\nstderr:\n" + stderr : "stderr:\n" + stderr;
            _toastRequested(1, I18n.tr("Background authentication sync failed. Trying terminal mode."), details, "", "auth-sync");
            _launchAuthApplyTerminalFallback(false, "");
        }
    }, 0, null, null);
}

function _launchAuthApplyTerminalFallback(fromPrecheck, details) {
    _authApplyTerminalFallbackFromPrecheck = fromPrecheck;
    if (details && details !== "") _toastRequested(0, I18n.tr("Authentication changes need sudo. Opening terminal so you can use password or fingerprint."), details, "", "auth-sync");
    _authApplyTerminalFallbackStderr = "";
    _procRunCommand("auth-apply-terminal", ["dms", "auth", "sync", "--terminal", "--yes"], function(stdout, exitCode, stderr) {
        _authApplyTerminalFallbackStderr = stderr || "";
        if (exitCode === 0) {
            const message = _authApplyTerminalFallbackFromPrecheck ? I18n.tr("Terminal opened. Complete authentication there; it will close automatically when done.") : I18n.tr("Terminal fallback opened. Complete authentication there; it will close automatically when done.");
            _toastRequested(0, message, "", "", "auth-sync");
        } else {
            let details = _authApplyTerminalFallbackStderr.trim();
            _toastRequested(2, I18n.tr("Terminal fallback failed. Install a supported terminal emulator or run 'dms auth sync' manually.") + " (exit " + exitCode + ")", details, "", "auth-sync");
        }
        _finishAuthApply();
    }, 0, null, null);
}

function _finishAuthApply() {
    const shouldRerun = _authApplyQueued || _authApplyRerunRequested;
    _authApplyRunning = false;
    _authApplyRerunRequested = false;
    if (shouldRerun) _startAuthApplyDebounce();
}

// --- Greeter auto-login sync pipeline ---
function _getGreeterAutoLoginSyncRunning() { return _greeterAutoLoginSyncRunning; }
function _getGreeterAutoLoginSyncQueued() { return _greeterAutoLoginSyncQueued; }
function _getGreeterAutoLoginSyncRerunRequested() { return _greeterAutoLoginSyncRerunRequested; }

function scheduleGreeterAutoLoginSync() {
    if (!_settingsRoot || _settingsRoot.isGreeterMode) return;
    _greeterAutoLoginSyncQueued = true;
    if (_greeterAutoLoginSyncRunning) {
        _greeterAutoLoginSyncRerunRequested = true;
        return;
    }
    _startGreeterAutoLoginSyncDebounce();
}

function _startGreeterAutoLoginSyncDebounce() {
    if (_greeterAutoLoginSyncDebounceTimer) clearTimeout(_greeterAutoLoginSyncDebounceTimer);
    _greeterAutoLoginSyncDebounceTimer = setTimeout(_beginGreeterAutoLoginSync, 300);
}

function _beginGreeterAutoLoginSync() {
    if (!_greeterAutoLoginSyncQueued || _greeterAutoLoginSyncRunning || !_settingsRoot || _settingsRoot.isGreeterMode) return;
    _greeterAutoLoginSyncQueued = false;
    _greeterAutoLoginSyncRerunRequested = false;
    _greeterAutoLoginSyncStdout = "";
    _greeterAutoLoginSyncStderr = "";
    _greeterAutoLoginSyncRunning = true;
    _runGreeterAutoLoginSyncSudoProbe();
}

function _runGreeterAutoLoginSyncSudoProbe() {
    _procRunCommand("greeter-autologin-sudo-probe", ["sudo", "-n", "true"], function(_stdout, _exitCode, stderr) {
        if (_exitCode === 0) {
            const enabling = _settingsRoot && _settingsRoot.greeterAutoLogin;
            _toastRequested(1, enabling ? I18n.tr("Applying auto-login on startup...") : I18n.tr("Disabling auto-login on startup..."), "", "dms-greeter sync --autologin", "greeter-autologin-sync");
            _runGreeterAutoLoginSyncProcess();
        } else {
            _deferGreeterAutoLoginSyncToPill("");
        }
    }, 0, null, null);
}

function _runGreeterAutoLoginSyncProcess() {
    _procRunCommand("greeter-autologin-sync", ["dms-greeter", "sync", "--yes", "--autologin"], function(stdout, _exitCode, stderr) {
        const out = (stdout || "").trim();
        const err = (stderr || "").trim();
        if (_exitCode === 0) {
            let details = out;
            if (err !== "") details = details !== "" ? details + "\n\nstderr:\n" + err : "stderr:\n" + err;
            _greeterAutoLoginSyncSuccessToast(details);
            _finishGreeterAutoLoginSync();
        } else {
            let details = "";
            if (out !== "") details = out;
            if (err !== "") details = details !== "" ? details + "\n\nstderr:\n" + err : "stderr:\n" + err;
            _deferGreeterAutoLoginSyncToPill(details);
        }
    }, 0, null, null);
}

function _deferGreeterAutoLoginSyncToPill(details) {
    _toastCategoryDismissed("greeter-autologin-sync");
    if (_settingsRoot) SessionData.set("greeterSyncPending", true);
    _toastRequested(1, I18n.tr("Auto-login change needs a sync"), I18n.tr("Administrator access is required. Use the Sync button in Settings → Greeter to apply.") + (details ? "\n\n" + details : ""), "dms-greeter sync --autologin", "greeter-autologin-sync");
    _finishGreeterAutoLoginSync();
}

function _greeterAutoLoginSyncSuccessToast(details) {
    const enabling = _settingsRoot && _settingsRoot.greeterAutoLogin;
    _toastCategoryDismissed("greeter-autologin-sync");
    if (enabling) {
        _toastRequested(1, I18n.tr("Auto-login enabled"), I18n.tr("You'll skip the greeter password after the next reboot. The lock screen and signing out still require your password.") + (details ? "\n\n" + details : ""), "", "");
    } else {
        _toastRequested(0, I18n.tr("Auto-login disabled"), I18n.tr("You'll enter your password at the greeter after the next reboot.") + (details ? "\n\n" + details : ""), "", "");
    }
}

function _finishGreeterAutoLoginSync() {
    const shouldRerun = _greeterAutoLoginSyncQueued || _greeterAutoLoginSyncRerunRequested;
    _greeterAutoLoginSyncRunning = false;
    _greeterAutoLoginSyncRerunRequested = false;
    if (shouldRerun) _startGreeterAutoLoginSyncDebounce();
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
        const entry = _pamWatchers[w.key];
        const watcher = Qt.createQmlObject('import QtQuick; import Quickshell.Io; FileView { path: "' + w.path + '"; printErrors: false; property var entry; onLoaded: { entry.content = text(); } onLoadFailed: { entry.content = ""; } }', _Quickshell);
        watcher.entry = entry;
        _pamWatchers[w.key].watcher = watcher;
    }
}

function _initU2fKeysWatcher() {
    const homeDir = _Quickshell.env("HOME") || "";
    _pamWatchers.u2fKeys.path = homeDir ? homeDir + "/.config/Yubico/u2f_keys" : "";
    if (_pamWatchers.u2fKeys.path) {
        const watcher = Qt.createQmlObject('import QtQuick; import Quickshell.Io; FileView { path: "' + _pamWatchers.u2fKeys.path + '"; watchChanges: true; printErrors: false; property var entry; onLoaded: { entry.content = text(); } onLoadFailed: { entry.content = ""; } }', _Quickshell);
        watcher.entry = _pamWatchers.u2fKeys;
        _pamWatchers.u2fKeys.watcher = watcher;
    }
}

function _updateCustomU2fWatcher() {
    if (!_settingsRoot) return;
    const path = _settingsRoot.lockU2fPamPath || "";
    _pamWatchers.customU2f.path = path;
    if (_pamWatchers.customU2f.watcher) {
        _pamWatchers.customU2f.watcher.path = path;
    } else if (path) {
        const watcher = Qt.createQmlObject('import QtQuick; import Quickshell.Io; FileView { path: "' + path + '"; printErrors: false; property var entry; onLoaded: { entry.content = text(); } onLoadFailed: { entry.content = ""; } }', _Quickshell);
        watcher.entry = _pamWatchers.customU2f;
        _pamWatchers.customU2f.watcher = watcher;
    }
}

// --- Helper functions for external use ---
function _toastRequested(severity, title, body, command, category) {
    if (typeof ToastService !== "undefined") ToastService.show(severity, title, body, command, category);
}

function _toastCategoryDismissed(category) {
    if (typeof ToastService !== "undefined") ToastService.dismissCategory(category);
}

// --- Module initialization ---
function init(configPath, Quickshell) {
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
}

// --- Helper functions for external use ---
function _toastRequested(severity, title, body, command, category) {
    if (typeof ToastService !== "undefined") ToastService.show(severity, title, body, command, category);
}

function _toastCategoryDismissed(category) {
    if (typeof ToastService !== "undefined") ToastService.dismissCategory(category);
}

// --- Module initialization ---
function init(configPath, Quickshell) {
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
}

// --- Helper functions for external use ---
function _toastRequested(severity, title, body, command, category) {
    if (typeof ToastService !== "undefined") ToastService.show(severity, title, body, command, category);
}

function _toastCategoryDismissed(category) {
    if (typeof ToastService !== "undefined") ToastService.dismissCategory(category);
}

// --- Module initialization ---
function init(configPath, Quickshell) {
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
}

// --- Helper functions for external use ---
function _toastRequested(severity, title, body, command, category) {
    if (typeof ToastService !== "undefined") ToastService.show(severity, title, body, command, category);
}

function _toastCategoryDismissed(category) {
    if (typeof ToastService !== "undefined") ToastService.dismissCategory(category);
}

// --- Module initialization ---
function init(configPath, Quickshell) {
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
}

// --- Helper functions for external use ---
function _toastRequested(severity, title, body, command, category) {
    if (typeof ToastService !== "undefined") ToastService.show(severity, title, body, command, category);
}

function _toastCategoryDismissed(category) {
    if (typeof ToastService !== "undefined") ToastService.dismissCategory(category);
}