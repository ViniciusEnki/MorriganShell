import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Widgets

StyledRect {
    id: root

    property string iconName: ""
    property bool iconFilled: false
    property int iconSize: Style.iconSize - 4
    property color iconColor: Style.surfaceText
    property color backgroundColor: "transparent"
    property bool circular: true
    property int buttonSize: 32
    property var tooltipText: null
    property string tooltipSide: "bottom"
    readonly property alias pressed: stateLayer.pressed

    // Settings Interface scoped overrides. Sentinels ("default" / -1) keep the
    // current Style value, so action buttons outside Settings are unaffected.
    property string abBgColor: "default"
    property string abIconColor: "default"
    property int abSizeOverride: -1
    property int abRadiusOverride: -1

    readonly property color effAbBgColor: abBgColor !== "default" ? Qt.color(abBgColor) : backgroundColor
    readonly property color effAbIconColor: abIconColor !== "default" ? Qt.color(abIconColor) : iconColor
    readonly property int effAbSize: abSizeOverride >= 0 ? abSizeOverride : buttonSize
    readonly property int effAbRadius: abRadiusOverride >= 0 ? abRadiusOverride : Style.cornerRadius

    signal clicked
    signal entered
    signal exited

    width: effAbSize
    height: effAbSize
    radius: effAbRadius
    color: effAbBgColor
    activeFocusOnTab: enabled

    Keys.onPressed: event => {
        if (!root.enabled)
            return;
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.clicked();
            event.accepted = true;
            break;
        }
    }

    FocusRing {}

    DankIcon {
        anchors.centerIn: parent
        name: root.iconName
        filled: root.iconFilled
        size: root.iconSize
        color: effAbIconColor
    }

    StateLayer {
        id: stateLayer
        disabled: !root.enabled
        stateColor: Style.primary
        cornerRadius: root.radius
        onClicked: root.clicked()
        onEntered: root.entered()
        onExited: root.exited()
        tooltipText: root.tooltipText
        tooltipSide: root.tooltipSide
    }
}
