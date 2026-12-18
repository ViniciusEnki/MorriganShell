import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Widgets

Item {
    id: toggle

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    // API
    property bool checked: false
    property bool toggling: false
    property string text: ""
    property string description: ""
    property color descriptionColor: Style.surfaceVariantText
    property bool hideText: false

    signal clicked
    signal toggled(bool checked)
    signal toggleCompleted(bool checked)

    readonly property bool showText: text && !hideText

    readonly property int trackWidth: effToggleWidth
    readonly property int trackHeight: effToggleHeight
    readonly property int insetCircle: Math.round(Math.min(trackHeight * 0.8, trackWidth * 0.65))

    // Style inputs supplied by the shell wrapper.
    property string toggleTrackColorOn: "default"
    property string toggleTrackColorOff: "default"
    property string toggleThumbColorOn: "default"
    property string toggleThumbColorOff: "default"
    property string toggleTextColor: "default"
    property string toggleBorderColor: "default"
    property int toggleRadius: -1
    property int toggleWidth: 52
    property int toggleHeight: 30
    property real toggleOpacity: 1.0

    readonly property color effToggleTrackColorOn: toggleTrackColorOn !== "default" ? Qt.color(toggleTrackColorOn) : Style.primary
    readonly property color effToggleTrackColorOff: toggleTrackColorOff !== "default" ? Qt.color(toggleTrackColorOff) : Style.surfaceVariantAlpha
    readonly property color effToggleThumbColorOn: toggleThumbColorOn !== "default" ? Qt.color(toggleThumbColorOn) : Style.surface
    readonly property color effToggleThumbColorOff: toggleThumbColorOff !== "default" ? Qt.color(toggleThumbColorOff) : Style.outline
    readonly property color effToggleTextColor: toggleTextColor !== "default" ? Qt.color(toggleTextColor) : Style.surfaceText
    readonly property color effToggleBorderColor: toggleBorderColor !== "default" ? Qt.color(toggleBorderColor) : Style.outline
    readonly property int effToggleRadius: toggleRadius >= 0 ? toggleRadius : Style.cornerRadius
    readonly property int effToggleWidth: toggleWidth >= 0 ? toggleWidth : 52
    readonly property int effToggleHeight: toggleHeight >= 0 ? toggleHeight : 30
    readonly property real effToggleOpacity: toggleOpacity >= 0 ? toggleOpacity : 1.0

    implicitWidth: effToggleWidth
    implicitHeight: showText ? Math.max(effToggleHeight, textColumn.implicitHeight + Style.spacingM * 2) : effToggleHeight
    opacity: effToggleOpacity
    width: showText ? parent.width : effToggleWidth
    height: implicitHeight
    activeFocusOnTab: enabled

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            toggle.handleClick();
            event.accepted = true;
            break;
        }
    }

    function handleClick() {
        if (!enabled)
            return;
        clicked();
        toggled(!checked);
    }

    StyledRect {
        id: background
        anchors.fill: parent
        radius: showText ? effToggleRadius : 0
        color: "transparent"
        visible: showText

        StateLayer {
            visible: showText
            disabled: !toggle.enabled
            stateColor: Style.primary
            cornerRadius: parent.radius
            onClicked: toggle.handleClick()
        }
    }

    Row {
        anchors.left: parent.left
        anchors.right: toggleTrack.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Style.spacingM
        anchors.rightMargin: Style.spacingM
        spacing: Style.spacingXS
        visible: showText

        Column {
            id: textColumn
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.spacingXS

            StyledText {
                text: toggle.text
                font.pixelSize: Style.fontSizeMedium
                font.weight: Font.Medium
                color: effToggleTextColor
                wrapMode: Text.Wrap
                opacity: toggle.enabled ? 1 : 0.4
                width: parent.width
                horizontalAlignment: Text.AlignLeft
            }

            StyledText {
                text: toggle.description
                font.pixelSize: Style.fontSizeSmall
                color: toggleTextColor !== "default" ? Qt.color(toggleTextColor) : toggle.descriptionColor
                wrapMode: Text.WordWrap
                width: parent.width
                visible: toggle.description.length > 0
                horizontalAlignment: Text.AlignLeft
            }
        }
    }

    StyledRect {
        id: toggleTrack

        width: effToggleWidth
        height: effToggleHeight
        anchors.right: parent.right
        anchors.rightMargin: showText ? Style.spacingM : 0
        anchors.verticalCenter: parent.verticalCenter
        radius: effToggleRadius

        // Distinguish disabled checked vs unchecked so unchecked disabled switches don't look enabled
        color: !toggle.enabled ? (toggle.checked ? Qt.alpha(Style.surfaceText, 0.12) : Style.withAlpha(Qt.alpha(Style.surfaceText, 0.12), 0)) : (toggle.checked ? effToggleTrackColorOn : effToggleTrackColorOff)
        opacity: toggle.toggling ? 0.6 : 1

        // M3 disabled unchecked border: on surface 12% opacity
        border.color: toggle.checked ? Style.withAlpha(Style.outline, 0) : (!toggle.enabled ? Qt.alpha(Style.surfaceText, 0.12) : effToggleBorderColor)

        readonly property int pad: Math.round(Math.min((height - thumb.width) / 2, width * (toggle.checked ? 0.1 : 0.16)))
        readonly property int edgeLeft: pad
        readonly property int edgeRight: width - thumb.width - pad

        StyledRect {
            id: thumb

            width: toggle.checked ? insetCircle : Math.round(insetCircle * 5 / 6)
            height: width
            radius: effToggleRadius
            anchors.verticalCenter: parent.verticalCenter

            // M3 disabled thumb:
// checked = solid surface | unchecked = outlined off-state thumb
            color: !toggle.enabled ? (toggle.checked ? effToggleThumbColorOn : Style.withAlpha(effToggleThumbColorOff, 0)) : (toggle.checked ? effToggleThumbColorOn : effToggleThumbColorOff)
            border.color: !toggle.enabled ? (toggle.checked ? Style.withAlpha(Qt.alpha(Style.surfaceText, 0.38), 0) : Qt.alpha(Style.surfaceText, 0.38)) : effToggleBorderColor
            border.width: (toggle.checked && toggle.enabled) ? 1 : 2

            x: toggle.checked ? toggleTrack.edgeRight : toggleTrack.edgeLeft

            Behavior on x {
                SequentialAnimation {
                    NumberAnimation {
                        duration: Appearance.anim.durations.normal
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                    ScriptAction {
                        script: {
                            toggle.toggleCompleted(toggle.checked);
                        }
                    }
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.durations.normal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.emphasized
                }
            }

            Behavior on border.width {
                NumberAnimation {
                    duration: Appearance.anim.durations.normal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.emphasized
                }
            }

            DankIcon {
                id: checkIcon
                anchors.centerIn: parent
                name: "check"
                size: Math.round(thumb.width * 5 / 6)
                // M3 disabled icon: on surface 38%
                color: toggle.enabled ? effToggleTextColor : Qt.alpha(effToggleTextColor, 0.38)
                filled: true
                opacity: (toggle.checked && toggle.enabled) ? 1 : 0
                scale: (toggle.checked && toggle.enabled) ? 1 : 0.6

                Behavior on opacity {
                    NumberAnimation {
                        duration: Anims.durShort
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Anims.emphasized
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: Anims.durShort
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Anims.emphasized
                    }
                }
            }
        }

        StateLayer {
            disabled: !toggle.enabled
            stateColor: Style.primary
            cornerRadius: parent.radius
            onClicked: toggle.handleClick()
        }

        FocusRing {
            visible: toggle.activeFocus
        }
    }
}
