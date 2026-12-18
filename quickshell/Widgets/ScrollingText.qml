pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Services

Item {
    id: root

    property alias text: label.text
    property alias font: label.font
    property alias color: label.color
    property bool active: true
    property bool scrollingEnabled: SettingsData.scrollTitleEnabled
    property real holdStartMs: 2000
    property real holdEndMs: 2000
    property real pxPerMs: 1 / 60
    property real overscroll: 5
    property bool continuous: false
    property real repeatGap: 24
    readonly property real cycleWidth: Math.ceil(label.implicitWidth) + Math.max(0, repeatGap)
    property bool animateTextChange: false
    readonly property alias contentWidth: label.contentWidth
    readonly property alias implicitTextWidth: label.implicitWidth
    readonly property alias implicitTextHeight: label.implicitHeight
    readonly property bool needsScrolling: width > 0 && label.implicitWidth > width && scrollingEnabled
    readonly property bool scrollActive: needsScrolling && visible && (Window.window?.visible ?? false) && active
    readonly property real maxScrollOffset: continuous ? cycleWidth : Math.max(0, label.implicitWidth - width + overscroll)

    property real scrollOffset: 0
    property int scrollDirection: 1
    property real scrollHoldMs: holdStartMs
    property real textShift: 0

    function resetScroll() {
        scrollOffset = 0;
        scrollDirection = 1;
        scrollHoldMs = holdStartMs;
    }

    function stepScroll(deltaMs) {
        if (scrollHoldMs > 0) {
            scrollHoldMs -= deltaMs;
            return;
        }
        if (continuous) {
            scrollOffset = (scrollOffset + deltaMs * pxPerMs) % cycleWidth;
            return;
        }
        const next = scrollOffset + scrollDirection * deltaMs * pxPerMs;
        if (next >= maxScrollOffset) {
            scrollOffset = maxScrollOffset;
            scrollDirection = -1;
            scrollHoldMs = holdEndMs;
            return;
        }
        if (next <= 0) {
            scrollOffset = 0;
            scrollDirection = 1;
            scrollHoldMs = holdStartMs;
            return;
        }
        scrollOffset = next;
    }

    onCycleWidthChanged: if (continuous) resetScroll()
    onHoldStartMsChanged: if (continuous) resetScroll()
    onScrollActiveChanged: {
        if (!scrollActive)
            resetScroll();
    }

    clip: true
    implicitHeight: label.implicitHeight

    StyledText {
        id: label

        anchors.verticalCenter: parent.verticalCenter
        wrapMode: Text.NoWrap
        width: root.continuous && root.needsScrolling ? implicitWidth : Math.min(implicitWidth, root.width)
        elide: root.scrollingEnabled ? Text.ElideNone : Text.ElideRight
        x: Math.round((root.needsScrolling ? -Math.min(root.scrollOffset, root.maxScrollOffset) : 0) + root.textShift)
        opacity: 1

        onTextChanged: {
            root.resetScroll();
            root.textShift = 0;
            if (!root.animateTextChange)
                return;
            textChangeAnimation.restart();
        }
    }

    // A second copy fills the viewport as the first leaves it. Advancing by
    // one complete cycle puts the same glyphs at exactly the same positions.
    StyledText {
        visible: root.continuous && root.scrollActive
        anchors.verticalCenter: parent.verticalCenter
        x: label.x + root.cycleWidth
        text: visible ? label.text : ""
        font: label.font
        color: label.color
        wrapMode: Text.NoWrap
        elide: Text.ElideNone
    }

    // Timer stepping, not NumberAnimation: a running animation commits frames every vsync (#2863).
    // Only the back-and-forth mode shares Cava ticks. The loop uses elapsed time.
    Timer {
        property double lastTick
        interval: root.continuous ? 32 : 60
        repeat: true
        onRunningChanged: lastTick = Date.now()
        running: root.scrollActive
        onTriggered: {
            if (root.continuous) {
                const now = Date.now();
                root.stepScroll(Math.max(0, Math.min(100, now - lastTick)));
                lastTick = now;
                return;
            }
            if (cavaTickWatch.running)
                return;
            root.stepScroll(60);
        }
    }

    Timer {
        id: cavaTickWatch
        interval: 150
    }

    Connections {
        target: CavaService
        enabled: !root.continuous && root.scrollActive && SettingsData.audioVisualizerEnabled && CavaService.cavaAvailable
        function onValuesChanged() {
            cavaTickWatch.restart();
            root.stepScroll(40);
        }
    }

    SequentialAnimation {
        id: textChangeAnimation

        ParallelAnimation {
            NumberAnimation {
                target: label
                property: "opacity"
                from: 0.7
                to: 1
                duration: Theme.shortDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.expressiveCurves.emphasizedDecel
            }

            NumberAnimation {
                target: root
                property: "textShift"
                from: 4
                to: 0
                duration: Theme.shortDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.expressiveCurves.emphasizedDecel
            }
        }
    }
}
