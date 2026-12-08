import QtQuick
import qs.Common
import qs.Services
import qs.Widgets

DankOSD {
    id: root

    osdWidth: Theme.iconSize + Theme.spacingS * 2
    osdHeight: Theme.iconSize + Theme.spacingS * 2
    autoHideInterval: 2000
    enableMouseInteraction: false

    property bool lastCapsLockState: false

    Connections {
        target: CapsLockService

        function onCapsLockStateChanged() {
            if (lastCapsLockState !== CapsLockService.capsLockState && SettingsData.osdCapsLockEnabled) {
                root.show()
            }
            lastCapsLockState = CapsLockService.capsLockState
        }
    }

    Component.onCompleted: {
        lastCapsLockState = CapsLockService.capsLockState
    }

    content: DankIcon {
        anchors.centerIn: parent
        name: CapsLockService.capsLockState ? "shift_lock" : "shift_lock_off"
        size: Theme.iconSize
        color: Theme.primary
    }
}
