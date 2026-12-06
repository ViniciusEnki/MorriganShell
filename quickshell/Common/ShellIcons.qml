pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common

Singleton {
    id: root

    readonly property string _baseUrl: "file://" + Theme.shellDir + "/assets/icons"

    // Compositor logos
    readonly property string compositorHyprland: _baseUrl + "/compositors/hyprland.svg"
    readonly property string compositorNiri: _baseUrl + "/compositors/niri.svg"
    readonly property string compositorSway: _baseUrl + "/compositors/sway.svg"
    readonly property string compositorLabwc: _baseUrl + "/compositors/labwc.png"
    readonly property string compositorMangowc: _baseUrl + "/compositors/mangowc.png"
    readonly property string compositorMiraclewm: _baseUrl + "/compositors/miraclewm.svg"
    readonly property string compositorAqueous: _baseUrl + "/compositors/aqueous.svg"

    // Dynamic compositor lookup map — preserves AboutTab/LauncherLogo aliases
    readonly property var compositorLogoMap: {
        "hyprland": root.compositorHyprland,
        "niri": root.compositorNiri,
        "sway": root.compositorSway,
        "scroll": root.compositorSway,
        "miracle": root.compositorMiraclewm,
        "mango": root.compositorMangowc,
        "labwc": root.compositorLabwc,
        "aqueous": root.compositorAqueous,
    }

    // Package source logos
    readonly property string packageSourceAppimage: _baseUrl + "/package-sources/appimage.svg"
    readonly property string packageSourceFlatpak: _baseUrl + "/package-sources/flatpak.svg"
    readonly property string packageSourceSnap: _baseUrl + "/package-sources/snap.svg"
    readonly property string packageSourceNix: _baseUrl + "/package-sources/nix.svg"

    readonly property var packageSourceMap: {
        "flatpak": root.packageSourceFlatpak,
        "snap": root.packageSourceSnap,
        "appimage": root.packageSourceAppimage,
        "nix": root.packageSourceNix,
    }

    // Integration icons
    readonly property string integrationDiscord: _baseUrl + "/integrations/discord.svg"
    readonly property string integrationMatrix: _baseUrl + "/integrations/matrix.svg"
    readonly property string integrationReddit: _baseUrl + "/integrations/reddit.svg"

    readonly property var integrationMap: {
        "discord": root.integrationDiscord,
        "matrix": root.integrationMatrix,
        "reddit": root.integrationReddit,
    }

    // Branding assets
    readonly property string brandingDanklogo: _baseUrl + "/branding/danklogo.svg"
    readonly property string brandingDanklogoNormal: _baseUrl + "/branding/danklogo-normal.svg"
    readonly property string brandingDanklogo2: _baseUrl + "/branding/danklogo2.svg"
}