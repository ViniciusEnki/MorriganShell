pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Services
import qs.Modules.Notifications.Center

Rectangle {
    id: root

    required property var options
    required property var targetScreen
    required property var tracker
    required property bool live
    signal closeRequested()
    signal durationRequested(Item anchor)

    radius: Theme.ccRadius
    color: Theme.nestedSurface
    clip: true

    QtObject {
        id: embeddedHost
        readonly property bool hostOwnsHeight: true
        readonly property bool shouldBeVisible: root.live
        readonly property var screen: root.targetScreen
        readonly property var transientSurfaceTracker: root.tracker

        function close() { root.closeRequested(); }
        function requestSettings() {
            root.closeRequested();
            PopoutService.openSettingsWithTab("notifications", null, null);
        }
        function showDuration(anchor) { root.durationRequested(anchor); }
    }

    NotificationCenterContent {
        anchors.fill: parent
        host: embeddedHost
        displayOptions: root.options
    }
}
