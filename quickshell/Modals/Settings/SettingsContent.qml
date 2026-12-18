import QtQuick
import qs.Common
import qs.Modules.Settings
import qs.Services
import qs.Widgets
import qs.Modules.Settings.Widgets

FocusScope {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    property int currentIndex: 0
    property var parentModal: null
    property real leftInset: Theme.spacingS
    property real rightInset: Theme.spacingS
    property string pendingPluginId: ""

    focus: true

    function openPluginSettings(pluginId) {
        pendingPluginId = pluginId || "";
        if (currentIndex === 12)
            Qt.callLater(applyPendingPluginSettings);
    }

    function applyPendingPluginSettings() {
        if (!pendingPluginId || !pluginsLoader.item)
            return;
        pluginsLoader.item.openPluginSettings(pendingPluginId);
        pendingPluginId = "";
    }

    onCurrentIndexChanged: {
        if (currentIndex === 12 && pendingPluginId)
            Qt.callLater(applyPendingPluginSettings);
    }

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: root.leftInset
        anchors.rightMargin: root.rightInset
        anchors.topMargin: Theme.spacingL
        color: "transparent"

        Loader {
            anchors.fill: parent
            active: root.currentIndex === SettingsTabs.profile.tabIndex
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: UserProfileTab {
                    parentModal: root.parentModal
                }
            }
        }

        Loader {
            id: wallpaperLoader
            anchors.fill: parent
            active: root.currentIndex === 0
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                WallpaperTab {
                    parentModal: root.parentModal
                }
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: timeWeatherLoader
            anchors.fill: parent
            active: root.currentIndex === 1
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    TimeWeatherTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: keybindsLoader
            anchors.fill: parent
            active: root.currentIndex === 2
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: KeybindsTab {
                parentModal: root.parentModal
                requestedSearchQuery: root.parentModal?.keybindSearchQuery ?? ""
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: topBarHubLoader
            anchors.fill: parent
            active: root.currentIndex === 54 && (root.parentModal?.topBarSubPage ?? "") === ""
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    TopBarHubTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: appearanceHubLoader
            anchors.fill: parent
            active: root.currentIndex === 55 && (root.parentModal?.appearanceSubPage ?? "") === ""
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    AppearanceHubTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: settingsWindowLoader
            anchors.fill: parent
            active: root.currentIndex === 67
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    SettingsWindowTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: generalHubLoader
            anchors.fill: parent
            active: root.currentIndex === 56 && (root.parentModal?.generalSubPage ?? "") === ""
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    GeneralHubTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: topBarLoader
            anchors.fill: parent
            active: root.currentIndex === 3
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: TopBarTab {
                parentModal: root.parentModal
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: workspacesLoader
            anchors.fill: parent
            active: root.currentIndex === 4
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    WorkspacesTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: compositorLayoutLoader
            anchors.fill: parent
            active: root.currentIndex === 37
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    CompositorLayoutTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: windowRulesLoader

            property bool loadedOnce: false

            anchors.fill: parent
            active: root.currentIndex === 38 || loadedOnce
            visible: root.currentIndex === 38 && status === Loader.Ready
            focus: visible
            asynchronous: true

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    WindowRulesTab {
                        parentModal: root.parentModal
                        pageActive: root.currentIndex === 38
                    }
                }
            }

            onLoaded: loadedOnce = true
        }

        DankSpinner {
            anchors.centerIn: parent
            visible: root.currentIndex === 38 && windowRulesLoader.status === Loader.Loading
        }

        Loader {
            id: topBarAppearanceLoader
            anchors.fill: parent
            active: root.currentIndex === 6
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    TopBarTab {
                        parentModal: root.parentModal
                        appearanceOnly: true
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: dockLoader
            anchors.fill: parent
            active: root.currentIndex === 5
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                DockTab {
                    parentModal: root.parentModal
                }
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: displayHubLoader
            anchors.fill: parent
            active: root.currentIndex === 53 && (root.parentModal?.displaySubPage ?? "") === ""
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    DisplayHubTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: displayConfigLoader
            anchors.fill: parent
            active: root.currentIndex === 24
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    DisplayConfigTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: gammaControlLoader
            anchors.fill: parent
            active: root.currentIndex === 25
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    GammaControlTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: displayWidgetsLoader
            anchors.fill: parent
            active: root.currentIndex === 26
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    DisplayWidgetsTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: networkLoader
            anchors.fill: parent
            active: root.currentIndex === 7
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: NetworkTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: networkWifiLoader
            anchors.fill: parent
            active: root.currentIndex === 40
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: NetworkWifiTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: printerLoader
            anchors.fill: parent
            active: root.currentIndex === 8
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: PrinterTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: bluetoothLoader
            anchors.fill: parent
            active: root.currentIndex === 28
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: BluetoothTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: launcherLoader
            anchors.fill: parent
            active: root.currentIndex === 9
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: LauncherTab {
                parentModal: root.parentModal
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: themeColorsLoader
            anchors.fill: parent
            active: root.currentIndex === 10
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    ThemeColorsTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: lockScreenLoader
            anchors.fill: parent
            active: root.currentIndex === 11
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: LockScreenTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: greeterLoader
            anchors.fill: parent
            active: root.currentIndex === 31
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: GreeterTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: pluginsLoader
            anchors.fill: parent
            active: root.currentIndex === 12
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    PluginsTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
                if (active)
                    Qt.callLater(root.applyPendingPluginSettings);
            }

            onLoaded: {
                if (visible)
                    Qt.callLater(root.applyPendingPluginSettings);
            }
        }

        Loader {
            id: aboutLoader
            anchors.fill: parent
            active: root.currentIndex === 13
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    AboutTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: typographyMotionLoader
            anchors.fill: parent
            active: root.currentIndex === 14
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    TypographyMotionTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: soundsLoader
            anchors.fill: parent
            active: root.currentIndex === 15
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    SoundsTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: mediaPlayerLoader
            anchors.fill: parent
            active: root.currentIndex === 16
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: MediaPlayerTab {
                parentModal: root.parentModal
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: notificationsLoader
            anchors.fill: parent
            active: root.currentIndex === 17
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: NotificationsTab {
                    parentModal: root.parentModal
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            anchors.fill: parent
            active: root.currentIndex === 68
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    NotificationAppearanceTab {
                        parentModal: root.parentModal
                    }
                }
            }
        }

        Loader {
            id: osdLoader
            anchors.fill: parent
            active: root.currentIndex === 18
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: OSDTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: defaultAppsLoader
            anchors.fill: parent
            active: root.currentIndex === 34
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    DefaultAppsTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: runningAppsLoader
            anchors.fill: parent
            active: root.currentIndex === 19
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    RunningAppsTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: systemUpdaterLoader
            anchors.fill: parent
            active: root.currentIndex === 20
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    SystemUpdaterTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: powerSleepLoader
            anchors.fill: parent
            active: root.currentIndex === 21
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: PowerSleepTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: widgetsLoader

            property bool loadedOnce: false

            anchors.fill: parent
            active: root.currentIndex === 22 || loadedOnce
            visible: root.currentIndex === 22 && status === Loader.Ready
            focus: visible
            asynchronous: true

            sourceComponent: SettingsPageContainer {
                pageComponent: WidgetsTab {
                parentModal: root.parentModal
            }
            }

            onLoaded: {
                loadedOnce = true;
                if (visible && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
            onVisibleChanged: {
                if (visible && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        DankSpinner {
            anchors.centerIn: parent
            visible: root.currentIndex === 22 && widgetsLoader.status === Loader.Loading
        }

        Loader {
            id: clipboardLoader
            anchors.fill: parent
            active: root.currentIndex === 23
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: ClipboardTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: desktopWidgetsLoader
            anchors.fill: parent
            active: root.currentIndex === 27
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: DesktopWidgetsTab {
                parentModal: root.parentModal
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: audioLoader
            anchors.fill: parent
            active: root.currentIndex === 29
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: AudioTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: localeLoader
            anchors.fill: parent
            active: root.currentIndex === 30
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    LocaleTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: muxLoader
            anchors.fill: parent
            active: root.currentIndex === 32
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    MuxTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: frameLoader
            anchors.fill: parent
            active: root.currentIndex === 33
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    FrameTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: dankIslandLoader
            anchors.fill: parent
            active: root.currentIndex === 46
            visible: active
            focus: active
            sourceComponent: SettingsPageContainer {
                pageComponent: DankIslandTab {
                parentModal: root.parentModal
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: usersLoader
            anchors.fill: parent
            active: root.currentIndex === 35
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: UsersTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: autoStartLoader
            anchors.fill: parent
            active: root.currentIndex === 36
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: AutoStartTab {
                parentModal: root.parentModal
            }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: batteryLoader
            anchors.fill: parent
            active: root.currentIndex === 42
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: BatteryTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: dankDashLoader
            anchors.fill: parent
            active: root.currentIndex === 43
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: Component {
                    DankDashTab {
                        parentModal: root.parentModal
                    }
                }
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: mouseTouchpadLoader
            anchors.fill: parent
            active: root.currentIndex === 44
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: MouseTouchpadTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: keyboardLoader
            anchors.fill: parent
            active: root.currentIndex === 45
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: KeyboardTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: generalLoader
            anchors.fill: parent
            active: root.currentIndex === 48
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: GeneralTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: accessibilityLoader
            anchors.fill: parent
            active: root.currentIndex === 49
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: AccessibilityTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: focusLoader
            anchors.fill: parent
            active: root.currentIndex === 50
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: FocusTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }

        Loader {
            id: privacySecurityLoader
            anchors.fill: parent
            active: root.currentIndex === 52
            visible: active
            focus: active

            sourceComponent: SettingsPageContainer {
                pageComponent: PrivacySecurityTab {}
            }

            onActiveChanged: {
                if (active && item)
                    Qt.callLater(() => item.forceActiveFocus());
            }
        }
    }
}
