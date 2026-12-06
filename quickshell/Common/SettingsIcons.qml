pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common

Singleton {
    id: root

    readonly property string _baseUrl: "file://" + Theme.shellDir + "/assets/settings/icons/categories"

    readonly property string appearance: _baseUrl + "/appearance.svg"
    readonly property string display: _baseUrl + "/display.svg"
    readonly property string network: _baseUrl + "/network.svg"
    readonly property string sound: _baseUrl + "/sound.svg"
    readonly property string wallpaper: _baseUrl + "/wallpaper.svg"
    readonly property string accessibility: _baseUrl + "/accessibility.svg"
    readonly property string bluetooth: _baseUrl + "/bluetooth.svg"
    readonly property string battery: _baseUrl + "/battery.svg"
    readonly property string wifi: _baseUrl + "/wifi.svg"
    readonly property string general: _baseUrl + "/general.svg"
    readonly property string defaultApplications: _baseUrl + "/default-applications.svg"
    readonly property string locale: _baseUrl + "/locale.svg"
    readonly property string plugins: _baseUrl + "/plugins.svg"
    readonly property string about: _baseUrl + "/about.svg"
    readonly property string focus: _baseUrl + "/focus.svg"
    readonly property string mediaplayer: _baseUrl + "/mediaplayer.svg"
    readonly property string spotlight: _baseUrl + "/spotlight.svg"
    readonly property string lockscreen: _baseUrl + "/lockscreen.svg"
    readonly property string powerSleep: _baseUrl + "/power-sleep.svg"
    readonly property string privacySecurity: _baseUrl + "/privacy-security.svg"
    readonly property string users: _baseUrl + "/users.svg"
    readonly property string workspaces: _baseUrl + "/workspaces.svg"
    readonly property string topbar: _baseUrl + "/topbar.svg"
    readonly property string dock: _baseUrl + "/dock.svg"
    readonly property string notification: _baseUrl + "/notification.svg"
    readonly property string osd: _baseUrl + "/osd.svg"
    readonly property string clipboard: _baseUrl + "/clipboard.svg"
    readonly property string typography: _baseUrl + "/typography.svg"
}