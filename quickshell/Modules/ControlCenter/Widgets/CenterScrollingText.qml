import QtQuick
import qs.Common
import qs.Widgets

ScrollingText {
    readonly property var preferences: SettingsData.centerProfiles.options
    property bool media: false
    continuous: true
    scrollingEnabled: !SettingsData.reduceMotion && (media ? preferences.scrollMedia : preferences.scrollLabels)
    holdStartMs: preferences.textDelay
    pxPerMs: preferences.textSpeed / 1000
    repeatGap: preferences.textGap
    active: enabled
}
