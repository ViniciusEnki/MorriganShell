pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null

    property bool editingCritical: false
    property bool simulateHover: false
    readonly property NotificationPopupStyle appearance: editingCritical ? NotificationStyle.critical : NotificationStyle.normal

    component Reset: DankActionButton {
        required property string key
        buttonSize: 36
        iconName: "restart_alt"
        iconSize: Theme.iconSizeSmall
        tooltipText: I18n.tr("Reset to default")
        enabled: root.appearance.overrides[key] !== undefined
        opacity: enabled ? 1 : 0
        onClicked: root.appearance.set(key, undefined)
    }

    component Flag: Row {
        id: flag
        required property string key
        required property bool fallback
        property alias text: toggle.text
        width: parent.width

        SettingsToggleRow {
            id: toggle
            width: parent.width - flagReset.width
            checked: root.appearance.values[flag.key] ?? flag.fallback
            onToggled: checked => root.appearance.set(flag.key, checked)
        }

        Reset {
            id: flagReset
            key: flag.key
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    component Measure: Row {
        id: measure
        required property string key
        required property int fallback
        property alias text: slider.text
        property alias unit: slider.unit
        property alias description: slider.description
        width: parent.width

        SettingsSliderRow {
            id: slider
            width: parent.width - reset.width
            minimum: NotificationStyle.limits[measure.key][0]
            maximum: NotificationStyle.limits[measure.key][1]
            unit: " px"
            showInlineValue: true
            onSliderValueChanged: v => root.appearance.set(measure.key, v)

            Binding on value {
                value: root.appearance.values[measure.key] ?? measure.fallback
            }
        }

        Reset {
            id: reset
            key: measure.key
        }
    }

    component Shade: SettingsColorPicker {
        id: shade
        required property string key
        required property color fallback
        readonly property string choice: root.appearance.values[key] ?? ""
        pickerTitle: label
        colorMode: choice === "primary" || choice === "secondary" ? choice : "custom"
        customColor: root.appearance.resolve(key, fallback)
        onColorModeSelected: mode => {
            if (mode !== "custom")
                root.appearance.set(key, mode);
        }
        onCustomColorSelected: selectedColor => root.appearance.set(key, selectedColor.toString())

        DankActionButton {
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacingM
            anchors.top: parent.top
            anchors.topMargin: Theme.spacingXS
            visible: root.appearance.overrides[shade.key] !== undefined
            buttonSize: 32
            iconSize: Theme.iconSizeSmall
            iconName: "restart_alt"
            tooltipText: I18n.tr("Reset to default")
            onClicked: root.appearance.set(shade.key, undefined)
        }
    }

    Row {
        id: header
        width: parent.width
        spacing: Theme.spacingM

        DankActionButton {
            iconName: I18n.isRtl ? "chevron_right" : "chevron_left"
            iconSize: Theme.iconSize
            iconColor: Theme.surfaceText
            buttonSize: 36
            onClicked: root.parentModal?.setTabIndex(17)
        }

        StyledText {
            text: I18n.tr("Popup Appearance")
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Medium
            color: Theme.surfaceText
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        id: profiles
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingS
        width: parent.width
        spacing: Theme.spacingS

        Repeater {
            model: [I18n.tr("Normal"), I18n.tr("Critical"), I18n.tr("Hover")]

            DankButton {
                required property int index
                required property string modelData
                readonly property bool selected: index === 2 ? root.simulateHover : root.editingCritical === (index === 1)
                width: (profiles.width - profiles.spacing * 2) / 3
                buttonHeight: 34
                text: modelData
                backgroundColor: selected ? Theme.primaryContainer : Theme.surfaceContainerLow
                textColor: selected ? Theme.primary : Theme.surfaceVariantText
                onClicked: {
                    if (index === 2)
                        root.simulateHover = !root.simulateHover;
                    else
                        root.editingCritical = index === 1;
                }
            }
        }
    }

    NotificationPreview {
        id: preview
        appearance: root.appearance
        simulateHover: root.simulateHover
        availableHeight: root.height
        anchors.top: profiles.bottom
        anchors.topMargin: Theme.spacingS
    }

    DankFlickable {
        anchors.top: preview.bottom
        anchors.topMargin: Theme.spacingM
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        contentWidth: width
        contentHeight: controls.height + Theme.spacingXL
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Column {
            id: controls
            width: parent.width
            spacing: Theme.spacingL
            enabled: NotificationStyle.writable

            SettingsCard {
                collapsible: true
                expanded: true
                tab: "notification_appearance"
                settingKey: "notificationPopupCritical"
                title: I18n.tr("Critical accent")
                iconName: "warning"
                tags: ["notification", "popup", "critical"]
                visible: root.editingCritical
                onIsHighlightedChanged: {
                    if (isHighlighted) {
                        root.editingCritical = true;
                        expanded = true;
                    }
                }
                StyledText {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: Theme.surfaceVariantText
                    text: I18n.tr("Critical popups inherit normal settings. Reset a control to follow the normal style again.")
                }

                Measure {
                    key: "accentWidth"
                    text: I18n.tr("Accent width")
                    fallback: 7
                }

                Shade {
                    key: "accentColor"
                    label: I18n.tr("Accent color")
                    fallback: Theme.primary
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupContent"
                title: I18n.tr("Content")
                iconName: "text_fields"
                tags: ["notification", "popup", "content", "app", "name", "time", "font"]

                Flag {
                    key: "showApp"
                    text: I18n.tr("Show app name")
                    fallback: true
                }

                Flag {
                    key: "showTime"
                    text: I18n.tr("Show time")
                    fallback: true
                }

                Measure {
                    key: "summarySize"
                    text: I18n.tr("Summary Font Size")
                    fallback: SettingsData.notificationSummaryFontSize || Theme.fontSizeMedium
                }

                Measure {
                    key: "bodySize"
                    text: I18n.tr("Body Font Size")
                    fallback: SettingsData.notificationBodyFontSize || Theme.fontSizeSmall
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupStyle"
                tags: ["notification", "popup", "size", "radius", "width", "height", "border", "padding"]
                title: I18n.tr("Size and shape")
                iconName: "aspect_ratio"

                Measure {
                    key: "popupWidth"
                    text: I18n.tr("Width")
                    fallback: Math.round(root.appearance.automaticWidth(Screen.width))
                }
                Measure {
                    key: "minimumHeight"
                    text: I18n.tr("Minimum height")
                    description: I18n.tr("Use zero to fit the content.")
                    fallback: 0
                }
                Measure {
                    key: "padding"
                    text: I18n.tr("Inner Padding")
                    fallback: root.appearance.compact ? Theme.notificationCardPaddingCompact : Theme.notificationCardPadding
                }
                Measure {
                    key: "radius"
                    text: I18n.tr("Corner Radius")
                    description: I18n.tr("Connected popups use the frame radius.")
                    fallback: Theme.cornerRadius
                }
                Measure {
                    key: "borderWidth"
                    text: I18n.tr("Border Width")
                    fallback: root.editingCritical ? 2 : BlurService.borderWidth
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupColors"
                tags: ["notification", "popup", "color", "background", "border", "text"]
                title: I18n.tr("Popup colors")
                iconName: "palette"

                Shade {
                    key: "background"
                    label: I18n.tr("Background")
                    fallback: Theme.readableSurface
                }
                Shade {
                    key: "text"
                    label: I18n.tr("Text")
                    fallback: Theme.surfaceText
                }
                Shade {
                    key: "borderColor"
                    label: I18n.tr("Border Color")
                    fallback: root.editingCritical ? Theme.withAlpha(root.appearance.accentColor, 0.3) : BlurService.borderColor
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupIcon"
                title: I18n.tr("App icon")
                iconName: "apps"
                tags: ["notification", "popup", "icon", "background", "image"]

                Measure {
                    key: "iconSize"
                    text: I18n.tr("Icon Size")
                    fallback: root.appearance.compact ? Theme.notificationIconSizeCompact : Theme.notificationIconSizeNormal
                }

                Flag {
                    key: "iconBackgroundEnabled"
                    text: I18n.tr("Show icon background")
                    fallback: true
                }

                Shade {
                    key: "iconBackground"
                    label: I18n.tr("Background")
                    fallback: Theme.primaryHover
                }

                Measure {
                    key: "iconRadius"
                    text: I18n.tr("Corner Radius")
                    fallback: root.appearance.iconSize / 2
                }

                Measure {
                    key: "iconBorderWidth"
                    text: I18n.tr("Border Width")
                    fallback: 0
                }

                Shade {
                    key: "iconBorder"
                    label: I18n.tr("Border Color")
                    fallback: Theme.outline
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupButtons"
                tags: ["notification", "popup", "buttons", "alignment", "spacing", "actions"]
                title: I18n.tr("Action buttons")
                iconName: "smart_button"

                Flag {
                    key: "showActions"
                    text: I18n.tr("Show action buttons")
                    fallback: true
                }
                Row {
                    width: parent.width
                    SettingsDropdownRow {
                        width: parent.width - alignmentReset.width
                        text: I18n.tr("Alignment")
                        options: [I18n.tr("Left"), I18n.tr("Center"), I18n.tr("Right")]
                        currentValue: options[NotificationStyle.alignments.indexOf(root.appearance.values.alignment ?? "right")]
                        onValueChanged: value => root.appearance.set("alignment", NotificationStyle.alignments[options.indexOf(value)])
                    }
                    Reset {
                        id: alignmentReset
                        key: "alignment"
                    }
                }
                Measure {
                    key: "buttonHeight"
                    text: I18n.tr("Button Height")
                    fallback: root.appearance.compact ? 20 : 24
                }
                Measure {
                    key: "buttonRadius"
                    text: I18n.tr("Corner Radius")
                    fallback: Theme.notificationButtonCornerRadius
                }
                Measure {
                    key: "buttonPadding"
                    text: I18n.tr("Horizontal Padding")
                    fallback: Theme.spacingM / 2
                }
                Measure {
                    key: "buttonSpacing"
                    text: I18n.tr("Button spacing")
                    fallback: root.appearance.spacing
                }
                Shade {
                    key: "buttonBackground"
                    label: I18n.tr("Background")
                    fallback: "transparent"
                }
                Shade {
                    key: "buttonText"
                    label: I18n.tr("Text")
                    fallback: Theme.surfaceVariantText
                }
                Shade {
                    key: "buttonHover"
                    label: I18n.tr("Hover background")
                    fallback: Theme.withAlpha(Theme.primary, Theme.stateLayerHover)
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupProgress"
                title: I18n.tr("Timeout Progress Bar")
                iconName: "timer"
                tags: ["notification", "popup", "progress", "timer", "timeout", "bar"]
                StyledText {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: Theme.surfaceVariantText
                    text: I18n.tr("Only popups with an active timeout show a progress bar.")
                }

                Flag {
                    key: "showProgress"
                    text: I18n.tr("Show timeout progress bar")
                    fallback: SettingsData.notificationShowTimeoutBar
                }

                Flag {
                    key: "progressTop"
                    text: I18n.tr("Place at the top")
                    fallback: false
                }

                Measure {
                    key: "progressHeight"
                    text: I18n.tr("Height")
                    fallback: 3
                }

                Measure {
                    key: "progressRadius"
                    text: I18n.tr("Corner Radius")
                    fallback: root.appearance.progressHeight / 2
                }

                Measure {
                    key: "progressMargin"
                    text: I18n.tr("Horizontal margin")
                    fallback: root.appearance.radius
                }

                Measure {
                    key: "progressOffset"
                    text: I18n.tr("Distance from edge")
                    fallback: 0
                }

                Shade {
                    key: "progressColor"
                    label: I18n.tr("Progress color")
                    fallback: root.editingCritical ? Theme.error : Theme.primary
                }

                Shade {
                    key: "progressTrack"
                    label: I18n.tr("Track color")
                    fallback: "transparent"
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupHover"
                title: I18n.tr("Popup hover")
                iconName: "ads_click"
                tags: ["notification", "popup", "hover"]

                Measure {
                    key: "hoverScale"
                    text: I18n.tr("Surface scale")
                    fallback: 101
                    unit: "%"
                }

                Shade {
                    key: "hoverBackground"
                    label: I18n.tr("Background")
                    fallback: root.appearance.resolve("background", Theme.readableSurface)
                }

                Shade {
                    key: "hoverText"
                    label: I18n.tr("Text")
                    fallback: root.appearance.resolve("text", Theme.surfaceText)
                }

                Measure {
                    key: "hoverBorderWidth"
                    text: I18n.tr("Border Width")
                    fallback: root.appearance.values.borderWidth ?? (root.editingCritical ? 2 : BlurService.borderWidth)
                }

                Shade {
                    key: "hoverBorder"
                    label: I18n.tr("Border Color")
                    fallback: root.appearance.resolve("borderColor", BlurService.borderColor)
                }
            }

            SettingsCard {
                collapsible: true
                expanded: false
                onIsHighlightedChanged: if (isHighlighted) expanded = true
                tab: "notification_appearance"
                settingKey: "notificationPopupClose"
                title: I18n.tr("Close button")
                iconName: "close"
                tags: ["notification", "popup", "close"]

                Measure {
                    key: "closeSize"
                    text: I18n.tr("Button size")
                    fallback: root.appearance.compact ? 20 : 24
                }

                Measure {
                    key: "closeIconSize"
                    text: I18n.tr("Icon Size")
                    fallback: root.appearance.compact ? 14 : 16
                }

                Measure {
                    key: "closeRadius"
                    text: I18n.tr("Corner Radius")
                    fallback: Theme.cornerRadius
                }

                Measure {
                    key: "closeBorderWidth"
                    text: I18n.tr("Border Width")
                    fallback: 0
                }

                Shade {
                    key: "closeColor"
                    label: I18n.tr("Icon color")
                    fallback: Theme.surfaceText
                }

                Shade {
                    key: "closeBackground"
                    label: I18n.tr("Background")
                    fallback: "transparent"
                }

                Shade {
                    key: "closeBorder"
                    label: I18n.tr("Border Color")
                    fallback: Theme.outline
                }

                Shade {
                    key: "closeHoverColor"
                    label: I18n.tr("Hover icon color")
                    fallback: root.appearance.resolve("closeColor", Theme.surfaceText)
                }

                Shade {
                    key: "closeHoverBackground"
                    label: I18n.tr("Hover background")
                    fallback: root.appearance.resolve("closeBackground", "transparent")
                }

                Shade {
                    key: "closeHoverBorder"
                    label: I18n.tr("Hover border color")
                    fallback: root.appearance.resolve("closeBorder", Theme.outline)
                }
            }
        }
    }
}
