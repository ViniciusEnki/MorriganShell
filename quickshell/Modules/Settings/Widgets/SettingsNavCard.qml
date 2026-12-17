pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets

FocusScope {
    id: root

    property string iconName: ""
    property string title: ""
    property string description: ""
    property bool isActive: false
    property bool disabled: false
    property bool showChevron: true
    property bool visualFocus: false
    property bool _mousePressed: false

    signal clicked(bool keyboard)

    activeFocusOnTab: !disabled
    implicitWidth: parent ? parent.width : 400
    implicitHeight: card.implicitHeight

    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: description
    Accessible.onPressAction: if (!root.disabled) root.clicked(true)

    Keys.onPressed: event => {
        if (root.disabled)
            return;
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.visualFocus = true;
            root.clicked(true);
            event.accepted = true;
            break;
        }
    }

    onActiveFocusChanged: {
        if (activeFocus) {
            // Show visual focus only for keyboard-driven focus
            if (!root._mousePressed)
                root.visualFocus = true;
        } else {
            root.visualFocus = false;
            root._mousePressed = false;
        }
    }

    Rectangle {
        id: card

        anchors.fill: parent
        implicitHeight: contentRow.implicitHeight + Theme.spacingL * 2
        radius: SettingsData.settingsCardRadius
        color: {
            if (root.isActive)
                return SettingsData.settingsNavCardSelectedBg !== "default" ? Qt.color(SettingsData.settingsNavCardSelectedBg) : Theme.buttonBg;
            return SettingsData.settingsCardBgColor !== "default" ? Qt.color(SettingsData.settingsCardBgColor) : Theme.chipSurface;
        }
        border.color: root.visualFocus ? Theme.primary : (SettingsData.settingsCardBorderColor !== "default" ? Qt.color(SettingsData.settingsCardBorderColor) : Theme.outlineMedium)
        border.width: root.visualFocus ? 2 : SettingsData.settingsCardBorderWidth
        opacity: root.disabled ? SettingsData.settingsNavCardDisabledOpacity : 1.0

        Behavior on border.color {
            enabled: Theme.currentAnimationSpeed !== SettingsData.AnimationSpeed.None
            ColorAnimation {
                duration: Theme.shortDuration
                easing.type: Theme.standardEasing
            }
        }

        Rectangle {
            id: stateLayer
            anchors.fill: parent
            radius: parent.radius
            color: {
                if (root.disabled)
                    return "transparent";
                if (mouseArea.pressed)
                    return SettingsData.settingsNavCardPressedBg !== "default" ? Qt.color(SettingsData.settingsNavCardPressedBg) : Theme.surfaceText;
                if (root.visualFocus)
                    return Theme.primary;
                if (mouseArea.containsMouse)
                    return SettingsData.settingsNavCardHoverBg !== "default" ? Qt.color(SettingsData.settingsNavCardHoverBg) : Theme.surfaceText;
                return "transparent";
            }
            opacity: {
                if (root.disabled)
                    return 0;
                if (mouseArea.pressed)
                    return Theme.stateLayerPressed;
                if (root.visualFocus)
                    return Theme.stateLayerFocus;
                if (mouseArea.containsMouse)
                    return Theme.stateLayerHover;
                return 0;
            }

            Behavior on opacity {
                enabled: Theme.currentAnimationSpeed !== SettingsData.AnimationSpeed.None
                NumberAnimation {
                    duration: Theme.shortDuration
                    easing.type: Theme.standardEasing
                }
            }
        }

        DankRipple {
            id: ripple
            anchors.fill: parent
            cornerRadius: parent.radius
            rippleColor: Theme.surfaceText
        }

        RowLayout {
            id: contentRow

            anchors.fill: parent
            anchors.margins: Theme.spacingL
            spacing: SettingsData.settingsCardIconTextSpacing

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 20
                color: Theme.withAlpha(root.isActive ? Theme.buttonText : Theme.primary, 0.12)
                visible: root.iconName !== ""

                DankIcon {
                    anchors.centerIn: parent
                    name: root.iconName
                    size: SettingsData.settingsCardIconSize
                    color: root.isActive ? Theme.buttonText : SettingsData.settingsCardIconColor !== "default" ? Qt.color(SettingsData.settingsCardIconColor) : Theme.primary
                }
            }

            Column {
                Layout.fillWidth: true
                spacing: Theme.spacingXS

                StyledText {
                    width: parent.width
                    text: root.title
                    font.pixelSize: SettingsData.settingsCardTitleFontSize
                    font.weight: Font.Medium
                    color: root.isActive ? Theme.buttonText : SettingsData.settingsCardTitleColor !== "default" ? Qt.color(SettingsData.settingsCardTitleColor) : Theme.surfaceText
                    wrapMode: Text.WordWrap
                }

                StyledText {
                    width: parent.width
                    text: root.description
                    font.pixelSize: SettingsData.settingsCardTextFontSize
                    color: SettingsData.settingsCardTextColor !== "default" ? Qt.color(SettingsData.settingsCardTextColor) : Theme.surfaceVariantText
                    wrapMode: Text.WordWrap
                    visible: root.description !== ""
                }
            }

            DankIcon {
                Layout.alignment: Qt.AlignVCenter
                name: I18n.isRtl ? "chevron_left" : "chevron_right"
                size: SettingsData.settingsCardIconSize
                color: SettingsData.settingsCardTextColor !== "default" ? Qt.color(SettingsData.settingsCardTextColor) : Theme.surfaceVariantText
                visible: root.showChevron && !root.disabled
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: !root.disabled
            cursorShape: root.disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
            enabled: !root.disabled
            onPressed: mouse => {
                root._mousePressed = true;
                root.visualFocus = false;
                root.forceActiveFocus(Qt.MouseFocusReason);
                ripple.trigger(mouse.x, mouse.y);
            }
            onReleased: root._mousePressed = false
            onCanceled: root._mousePressed = false
            onClicked: root.clicked(false)
        }
    }
}
