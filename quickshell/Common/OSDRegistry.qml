pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.OSD
import qs.Modules.WorkspaceOverlays
import qs.Services

Singleton {
    id: root
    readonly property var log: Log.scoped("OSDRegistry")

    property bool osdSurfacesLoaded: false
    property int pendingOsdResumeReloads: 0

    readonly property var legacySystemLevelOsdScreens: {
        if (!SettingsData.dankIslandEnabled)
            return SettingsData.getFilteredScreens("osd");
        return SettingsData.getFilteredScreens("osd").filter(screen => root.dankIslandScreens.indexOf(screen) === -1);
    }

    readonly property var dankIslandScreens: Quickshell.screens.filter(screen => SettingsData.dankIslandCoversScreen(screen))

    function withoutDankIslandScreens(screens) {
        if (!SettingsData.dankIslandEnabled)
            return screens;
        return screens.filter(screen => root.dankIslandScreens.indexOf(screen) === -1);
    }

    function recreateOsdSurfaces() {
        OSDManager.currentOSDsByScreen = ({});
        osdSurfacesLoaded = false;
        osdSurfaceReloadTimer.restart();
    }

    Timer {
        id: osdResumeRecreateTimer
        interval: 400
        repeat: false
        onTriggered: {
            root.recreateOsdSurfaces();
            root.pendingOsdResumeReloads--;
            if (root.pendingOsdResumeReloads <= 0) {
                root.pendingOsdResumeReloads = 0;
                interval = 400;
                return;
            }
            interval = 1400;
            restart();
        }
    }

    Timer {
        id: osdSurfaceReloadTimer
        interval: 120
        repeat: false
        onTriggered: root.osdSurfacesLoaded = true
    }

    Timer {
        id: osdStartupTimer
        interval: 1000
        repeat: false
        running: true
        onTriggered: root.osdSurfacesLoaded = true
    }

    Connections {
        target: SessionService
        function onSessionResumed() {
            root.pendingOsdResumeReloads = 2;
            osdResumeRecreateTimer.interval = 400;
            osdResumeRecreateTimer.restart();
        }
    }

    Loader {
        id: osdSurfacesLoader
        active: root.osdSurfacesLoaded
        asynchronous: false
        sourceComponent: Component {
            Item {
                Variants {
                    model: root.legacySystemLevelOsdScreens
                    delegate: VolumeOSD {}
                }

                Variants {
                    model: SettingsData.getFilteredScreens("osd")
                    delegate: MediaVolumeOSD {}
                }

                Variants {
                    model: SettingsData.getFilteredScreens("osd")
                    delegate: MediaPlaybackOSD {}
                }

                Variants {
                    model: SettingsData.getFilteredScreens("osd")
                    delegate: MicVolumeOSD {}
                }

                Variants {
                    model: root.legacySystemLevelOsdScreens
                    delegate: BrightnessOSD {}
                }

                Variants {
                    model: SettingsData.getFilteredScreens("osd")
                    delegate: IdleInhibitorOSD {}
                }

                Variants {
                    model: SettingsData.osdPowerProfileEnabled ? SettingsData.getFilteredScreens("osd") : []
                    delegate: PowerProfileOSD {}
                }

                Variants {
                    model: SettingsData.getFilteredScreens("osd")
                    delegate: CapsLockOSD {}
                }

                Variants {
                    model: SettingsData.getFilteredScreens("osd")
                    delegate: AudioOutputOSD {}
                }
            }
        }
    }

    // Niri Overview Overlay
    LazyLoader {
        id: niriOverviewOverlayLoader
        active: CompositorService.isNiri && SettingsData.niriOverviewOverlayEnabled
        component: NiriOverviewOverlay {
            id: niriOverviewOverlay
        }
    }
}