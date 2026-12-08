pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services

Singleton {
    id: root
    readonly property var log: Log.scoped("CapsLockService")

    property bool capsLockState: false
    property bool initialized: false

    readonly property var capsLockPaths: [
        "/sys/class/leds/input29::capslock/brightness",
        "/sys/class/leds/input34::capslock/brightness"
    ]

    property string workingPath: ""

    Timer {
        id: pollTimer
        interval: 200
        running: true
        repeat: true
        onTriggered: root.checkCapsLock()
    }

    function readBrightnessFile(path) {
        Proc.runCommand("capslock-read-" + path.replace(/\//g, "-"), ["cat", path], (output, exitCode) => {
            if (exitCode === 0 && output) {
                const brightness = parseInt(output.trim(), 10);
                if (!isNaN(brightness)) {
                    const newState = brightness > 0;
                    if (newState !== root.capsLockState) {
                        root.capsLockState = newState;
                    }
                    if (!root.initialized) {
                        root.initialized = true;
                    }
                }
            }
        });
    }

    function checkCapsLock() {
        for (const path of root.capsLockPaths) {
            root.readBrightnessFile(path);
        }
    }

    Component.onCompleted: {
        root.checkCapsLock();
    }
}