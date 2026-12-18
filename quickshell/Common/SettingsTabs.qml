pragma Singleton

import QtQuick
import Quickshell
import qs.Services
import qs.Common

Singleton {
    readonly property var profile: ({
        "id": "profile",
        "text": I18n.tr("User profile"),
        "icon": "person",
        "tabIndex": 69
    })

    readonly property var structure: [
        profile,
        {
            "id": "wifi",
            "text": I18n.tr("Wifi"),
            "icon": "wifi",
            "svgIcon": SettingsIcons.wifi,
            "tabIndex": 40,
            "dmsOnly": true
        },
        {
            "id": "bluetooth",
            "text": I18n.tr("Bluetooth"),
            "icon": "bluetooth",
            "svgIcon": SettingsIcons.bluetooth,
            "tabIndex": 28
        },
        {
            "id": "network",
            "text": I18n.tr("Network"),
            "icon": "lan",
            "svgIcon": SettingsIcons.network,
            "dmsOnly": true,
            "tabIndex": 7
        },
        {
            "id": "battery",
            "text": I18n.tr("Battery"),
            "icon": "battery_charging_full",
            "svgIcon": SettingsIcons.battery,
            "tabIndex": 42
        },
        {
            "id": "divider1",
            "separator": true
        },
        {
            "id": "general",
            "text": I18n.tr("General"),
            "icon": "settings",
            "svgIcon": SettingsIcons.general,
            "tabIndex": 56,
            "hideChildrenInSidebar": true,
            "collapsedByDefault": false,
            "children": [
                {
                    "id": "default_apps",
                    "text": I18n.tr("Default Apps"),
                    "icon": "star",
                    "svgIcon": SettingsIcons.defaultApplications,
                    "tabIndex": 34
                },
                {
                    "id": "running_apps",
                    "text": I18n.tr("Running Apps"),
                    "icon": "app_registration",
                    "tabIndex": 19,
                    "hyprlandNiriOnly": true
                },
                {
                    "id": "window_rules",
                    "text": I18n.tr("Window Rules"),
                    "icon": "select_window",
                    "tabIndex": 38,
                    "windowRulesCapable": true
                },
                {
                    "id": "locale",
                    "text": I18n.tr("Locale"),
                    "icon": "language",
                    "svgIcon": SettingsIcons.locale,
                    "tabIndex": 30
                },
                {
                    "id": "updater",
                    "text": I18n.tr("System Updater"),
                    "icon": "refresh",
                    "tabIndex": 20,
                    "updaterOnly": true
                },
                {
                    "id": "plugins",
                    "text": I18n.tr("Plugins"),
                    "icon": "extension",
                    "svgIcon": SettingsIcons.plugins,
                    "tabIndex": 12
                },
                {
                    "id": "about",
                    "text": I18n.tr("About"),
                    "icon": "info",
                    "svgIcon": SettingsIcons.about,
                    "tabIndex": 13
                },
                {
                    "id": "multiplexers",
                    "text": I18n.tr("Multiplexers"),
                    "icon": "terminal",
                    "tabIndex": 32
                }
            ]
        },
        {
            "id": "accessibility",
            "text": I18n.tr("Accessibility"),
            "icon": "accessibility",
            "svgIcon": SettingsIcons.accessibility,
            "tabIndex": 49
        },
        {
            "id": "appearance",
            "text": I18n.tr("Appearance"),
            "icon": "palette",
            "svgIcon": SettingsIcons.appearance,
            "tabIndex": 55,
            "hideChildrenInSidebar": true,
            "children": [
                {
                    "id": "theme",
                    "text": I18n.tr("Theme & Colors"),
                    "icon": "format_paint",
                    "tabIndex": 10
                },
                {
                    "id": "typography",
                    "text": I18n.tr("Typography & Motion"),
                    "icon": "text_fields",
                    "svgIcon": SettingsIcons.typography,
                    "tabIndex": 14
                },
                {
                    "id": "time_weather",
                    "text": I18n.tr("Time & Weather"),
                    "icon": "schedule",
                    "tabIndex": 1
                },
                {
                    "id": "sounds",
                    "text": I18n.tr("Sounds"),
                    "icon": "volume_up",
                    "tabIndex": 15,
                    "soundsOnly": true
                },
                {
                    "id": "compositor_layout",
                    "text": CompositorService.isNiri ? "Niri" : (CompositorService.isHyprland ? "Hyprland" : "MangoWC"),
                    "icon": "layers",
                    "tabIndex": 37,
                    "layoutCapable": true
                },
                {
                    "id": "settings_window",
                    "text": I18n.tr("Settings Interface"),
                    "icon": "tune",
                    "tabIndex": 67
                }
            ]
        },
        {
            "id": "topbar",
            "text": I18n.tr("TopBar"),
            "icon": "toolbar",
            "svgIcon": SettingsIcons.topbar,
            "tabIndex": 54,
            "hideChildrenInSidebar": true,
            "children": [
                {
                    "id": "topbar_appearance",
                    "text": I18n.tr("Appearance"),
                    "icon": "palette",
                    "tabIndex": 6
                },
                {
                    "id": "topbar_settings",
                    "text": I18n.tr("General"),
                    "icon": "tune",
                    "tabIndex": 3
                },
                {
                    "id": "topbar_widgets",
                    "text": I18n.tr("Widgets"),
                    "icon": "widgets",
                    "tabIndex": 22
                },
                {
                    "id": "workspaces",
                    "text": I18n.tr("Workspaces"),
                    "icon": "view_module",
                    "svgIcon": SettingsIcons.workspaces,
                    "tabIndex": 4
                },
                {
                    "id": "frame",
                    "text": I18n.tr("Frame"),
                    "icon": "frame_source",
                    "tabIndex": 33,
                    "frameOnly": true
                },
                {
                    "id": "dank_island",
                    "text": I18n.tr("Island"),
                    "icon": "view_in_ar",
                    "tabIndex": 46,
                    "islandOnly": true
                },
                {
                    "id": "dashboard",
                    "text": I18n.tr("Dashboard"),
                    "icon": "space_dashboard",
                    "tabIndex": 43
                }
            ]
        },
        {
            "id": "desktop_dock",
            "text": I18n.tr("Dock"),
            "icon": "dock_to_bottom",
            "svgIcon": SettingsIcons.dock,
            "tabIndex": 5
        },
        {
            "id": "display",
            "text": I18n.tr("Display"),
            "icon": "monitor",
            "svgIcon": SettingsIcons.display,
            "tabIndex": 53,
            "collapsedByDefault": true,
            "hideChildrenInSidebar": true,
            "children": [
                {
                    "id": "display_config",
                    "text": I18n.tr("Configuration"),
                    "icon": "display_settings",
                    "tabIndex": 24
                },
                {
                    "id": "display_gamma",
                    "text": I18n.tr("Gamma Control"),
                    "icon": "brightness_6",
                    "tabIndex": 25
                },
                {
                    "id": "display_widgets",
                    "text": I18n.tr("Widgets", "settings_displays"),
                    "icon": "widgets",
                    "tabIndex": 26
                }
            ]
        },
        {
            "id": "spotlight",
            "text": I18n.tr("Spotlight"),
            "icon": "grid_view",
            "svgIcon": SettingsIcons.spotlight,
            "tabIndex": 9
        },
        {
            "id": "wallpaper",
            "text": I18n.tr("Wallpaper"),
            "icon": "wallpaper",
            "svgIcon": SettingsIcons.wallpaper,
            "tabIndex": 0
        },
        {
            "id": "divider_after_wallpaper",
            "separator": true
        },
        {
            "id": "notification",
            "text": I18n.tr("Notification"),
            "icon": "notifications",
            "svgIcon": SettingsIcons.notification,
            "tabIndex": 17,
            "hideChildrenInSidebar": true,
            "children": [
                {
                    "id": "notification_appearance",
                    "text": I18n.tr("Popup Appearance"),
                    "icon": "palette",
                    "tabIndex": 68
                }
            ]
        },
        {
            "id": "sound",
            "text": I18n.tr("Sound"),
            "icon": "volume_up",
            "svgIcon": SettingsIcons.sound,
            "tabIndex": 29
        },
        {
            "id": "focus",
            "text": I18n.tr("Focus"),
            "icon": "do_not_disturb",
            "svgIcon": SettingsIcons.focus,
            "tabIndex": 50
        },
        {
            "id": "media_player",
            "text": I18n.tr("Media Player"),
            "icon": "music_note",
            "svgIcon": SettingsIcons.mediaplayer,
            "tabIndex": 16
        },
        {
            "id": "divider_after_focus",
            "separator": true
        },
        {
            "id": "lock_screen",
            "text": I18n.tr("Lock Screen"),
            "icon": "lock",
            "svgIcon": SettingsIcons.lockscreen,
            "tabIndex": 11
        },
        {
            "id": "power_sleep",
            "text": I18n.tr("Power & Sleep"),
            "icon": "power_settings_new",
            "svgIcon": SettingsIcons.powerSleep,
            "tabIndex": 21
        },
        {
            "id": "privacy_security",
            "text": I18n.tr("Privacy & Security"),
            "icon": "security",
            "svgIcon": SettingsIcons.privacySecurity,
            "tabIndex": 52
        },
        {
            "id": "users_groups",
            "text": I18n.tr("Users & Groups"),
            "icon": "manage_accounts",
            "svgIcon": SettingsIcons.users,
            "tabIndex": 35
        },
        {
            "id": "divider_after_users_groups",
            "separator": true
        },
        {
            "id": "widgets_notifications",
            "text": I18n.tr("Widgets & Notifications"),
            "icon": "dashboard",
            "collapsedByDefault": true,
            "children": [
                {
                    "id": "osd",
                    "text": I18n.tr("On-screen Displays"),
                    "icon": "tune",
                    "svgIcon": SettingsIcons.osd,
                    "tabIndex": 18
                },
                {
                    "id": "desktop_widgets",
                    "text": I18n.tr("Desktop Widgets"),
                    "icon": "widgets",
                    "tabIndex": 27
                }
            ]
        },
        {
            "id": "dock_launcher",
            "text": I18n.tr("Dock & Launcher"),
            "icon": "shelf_auto_hide",
            "collapsedByDefault": true,
            "children": []
        },
        {
            "id": "keybinds",
            "text": I18n.tr("Keyboard Shortcuts"),
            "icon": "keyboard",
            "tabIndex": 2,
            "shortcutsOnly": true
        },
        {
            "id": "applications",
            "text": I18n.tr("Applications"),
            "icon": "apps",
            "collapsedByDefault": true,
            "children": [
                {
                    "id": "autostart",
                    "text": I18n.tr("Autostart Apps"),
                    "icon": "line_start",
                    "tabIndex": 36,
                    "autostartOnly": true
                }
            ]
        },
        {
            "id": "system",
            "text": I18n.tr("System"),
            "icon": "memory",
            "collapsedByDefault": true,
            "children": [
                {
                    "id": "mouse_touchpad",
                    "text": I18n.tr("Mouse & Touchpad"),
                    "icon": "mouse",
                    "tabIndex": 44,
                    "niriOnly": true
                },
                {
                    "id": "keyboard",
                    "text": I18n.tr("Keyboard"),
                    "icon": "keyboard",
                    "tabIndex": 45,
                    "niriOnly": true
                },
                {
                    "id": "clipboard",
                    "text": I18n.tr("Clipboard"),
                    "icon": "content_paste",
                    "svgIcon": SettingsIcons.clipboard,
                    "tabIndex": 23,
                    "clipboardOnly": true
                },
                {
                    "id": "printers",
                    "text": I18n.tr("Printers"),
                    "icon": "print",
                    "tabIndex": 8,
                    "cupsOnly": true
                }
            ]
        },
        {
            "id": "power_security",
            "text": I18n.tr("Power & Security"),
            "icon": "security",
            "collapsedByDefault": true,
            "children": [
                {
                    "id": "greeter",
                    "text": I18n.tr("Greeter"),
                    "icon": "login",
                    "tabIndex": 31,
                    "greeterOnly": true
                }
            ]
        }
    ]
}