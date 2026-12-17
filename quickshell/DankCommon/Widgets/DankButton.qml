import QtQuick
import QtQuick.Controls 2.15
import qs.DankCommon.Common
import qs.DankCommon.Widgets

Rectangle {
    id: root

    property string text: ""
    property string iconName: ""
    property int iconSize: Style.iconSizeSmall
    property bool hovered: mouseArea.containsMouse
    property bool pressed: mouseArea.pressed
    property color backgroundColor: Style.buttonBg
    property color textColor: Style.buttonText
    property int buttonHeight: 40
    property int horizontalPadding: Style.spacingL
    property bool enableScaleAnimation: false
    property bool enableRipple: Style.enableRippleEffects
    property string toolTip: ""

    // Settings Interface scoped overrides. Sentinels ("default" / -1) keep the
    // current Style/Theme value, so buttons outside Settings are unaffected.
    property string buttonBgColor: "default"
    property string buttonTextColor: "default"
    property string buttonIconColor: "default"
    property string buttonBorderColor: "default"
    property int buttonRadiusOverride: -1
    property int buttonHeightOverride: -1
    property int buttonPaddingHOverride: -1
    property int buttonIconSpacingOverride: -1
    property real buttonFontSizeOverride: -1
    property int buttonIconSizeOverride: -1
    property real buttonOpacityOverride: -1
    property int buttonPaddingVOverride: -1
    property int buttonFontWeightOverride: -1

    readonly property color effBgColor: buttonBgColor !== "default" ? Qt.color(buttonBgColor) : backgroundColor
    readonly property color effTextColor: buttonTextColor !== "default" ? Qt.color(buttonTextColor) : textColor
    readonly property color effIconColor: buttonIconColor !== "default" ? Qt.color(buttonIconColor) : textColor
    readonly property color effBorderColor: buttonBorderColor !== "default" ? Qt.color(buttonBorderColor) : "transparent"
    readonly property int effRadius: buttonRadiusOverride >= 0 ? buttonRadiusOverride : Style.cornerRadius
    readonly property int effHeight: buttonHeightOverride >= 0 ? buttonHeightOverride : buttonHeight
    readonly property int effPaddingH: buttonPaddingHOverride >= 0 ? buttonPaddingHOverride : Style.spacingL
    readonly property int effPaddingV: buttonPaddingVOverride >= 0 ? buttonPaddingVOverride : Style.spacingM
    readonly property int effIconSpacing: buttonIconSpacingOverride >= 0 ? buttonIconSpacingOverride : Style.spacingS
    readonly property real effFontSize: buttonFontSizeOverride >= 0 ? buttonFontSizeOverride : Style.fontSizeMedium
    readonly property int effFontWeight: buttonFontWeightOverride >= 0 ? buttonFontWeightOverride : Font.Medium
    readonly property int effIconSize: buttonIconSizeOverride >= 0 ? buttonIconSizeOverride : Style.iconSizeSmall
    readonly property real effOpacity: buttonOpacityOverride >= 0 ? buttonOpacityOverride : 1.0

    signal clicked

    width: Math.max(contentRow.implicitWidth + effPaddingH * 2, 64)
    height: effHeight
    radius: effRadius
    color: effBgColor
    opacity: enabled ? effOpacity : 0.4
    scale: (enableScaleAnimation && pressed) ? 0.98 : 1.0
    activeFocusOnTab: enabled

    ToolTip.visible: hovered && toolTip !== ""
    ToolTip.text: toolTip
    ToolTip.delay: 500
    ToolTip.timeout: 5000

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

    Rectangle {
        id: borderRect
        anchors.fill: parent
        radius: effRadius
        color: "transparent"
        border.color: effBorderColor
        border.width: buttonBorderColor !== "default" ? 1 : 0
        z: 0
    }

    Behavior on scale {
        enabled: enableScaleAnimation && Style.currentAnimationSpeed !== Style.AnimationSpeed.None
        NumberAnimation {
            easing.type: Easing.BezierSpline
            duration: 100
            easing.bezierCurve: Style.expressiveCurves.standard
        }
    }

    Rectangle {
        id: stateLayer
        anchors.fill: parent
        radius: parent.radius
        color: {
            if (pressed)
                return Style.withAlpha(root.textColor, 0.20);
            if (hovered)
                return Style.withAlpha(root.textColor, 0.12);
            return Style.withAlpha(root.textColor, 0);
        }

        Behavior on color {
            ColorAnimation {
                duration: Style.shorterDuration
                easing.type: Style.standardEasing
            }
        }
    }

    DankRipple {
        id: rippleLayer
        rippleColor: root.textColor
        cornerRadius: root.radius
        enableRipple: root.enableRipple
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        anchors.leftMargin: effPaddingH
        anchors.rightMargin: effPaddingH
        anchors.topMargin: effPaddingV
        anchors.bottomMargin: effPaddingV
        spacing: effIconSpacing

        DankIcon {
            name: root.iconName
            size: effIconSize
            color: effIconColor
            visible: root.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
        }

        StyledText {
            text: root.text
            font.pixelSize: effFontSize
            font.weight: effFontWeight
            color: effTextColor
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.enabled
        onPressed: mouse => {
            if (root.enableRipple)
                rippleLayer.trigger(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }
}
