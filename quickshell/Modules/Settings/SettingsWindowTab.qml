pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.DankCommon.Common as DC
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null
    readonly property string page: parentModal?.appearanceSubPage ?? ""
    readonly property bool isHub: page === "settings_window"

    component SectionTitle: StyledText {
        width: parent.width
        leftPadding: Theme.spacingM
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.DemiBold
        color: Theme.primary
        wrapMode: Text.WordWrap
    }

    component ColorRow: Item {
        id: row

        required property string settingKey
        required property string label
        required property color fallback
        readonly property string storedColor: SettingsData.interfaceValue(settingKey)
        readonly property string resolvedColor: SettingsData[settingKey]

        width: parent.width
        implicitHeight: picker.height

        SettingsColorPicker {
            id: picker
            width: parent.width
            label: row.label
            pickerTitle: row.label
            colorMode: row.storedColor === "primary" || row.storedColor === "secondary" ? row.storedColor : "custom"
            customColor: row.resolvedColor === "default" ? row.fallback : Qt.color(row.resolvedColor)
            onCustomColorSelected: selectedColor => SettingsData.set(row.settingKey, selectedColor.toString())
            onColorModeSelected: mode => {
                if (mode === "primary" || mode === "secondary")
                    SettingsData.set(row.settingKey, mode);
            }
        }

        DankActionButton {
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacingM
            anchors.top: parent.top
            anchors.topMargin: Theme.spacingXS
            buttonSize: 32
            iconSize: Theme.iconSizeSmall
            visible: row.storedColor !== "default"
            iconName: "restart_alt"
            tooltipText: I18n.tr("Reset to default")
            tooltipSide: "top"
            onClicked: SettingsData.set(row.settingKey, "default")
        }
    }

    property Component cardsContent: Component {
        SettingsCard {
            // Keep the editor usable even when card opacity is zero.
            opacity: 1
            settingKey: "settings_interface_cards"
            tags: ["settings", "interface", "cards", "appearance"]

            SectionTitle { text: I18n.tr("Layout") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardRadius"
                text: I18n.tr("Corner Radius")
                value: SettingsData.settingsCardRadius
                minimum: 0
                maximum: 40
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsCardRadius", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardRadius", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardPadding"
                text: I18n.tr("Inner Padding")
                value: SettingsData.settingsCardPadding
                minimum: 4
                maximum: 48
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 16
                onSliderValueChanged: v => SettingsData.set("settingsCardPadding", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardPadding", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardSpacing"
                text: I18n.tr("Header Spacing")
                description: I18n.tr("Space between the header and the content.")
                value: SettingsData.settingsCardSpacing
                minimum: 4
                maximum: 32
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsCardSpacing", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardSpacing", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardIconTextSpacing"
                text: I18n.tr("Icon and Title Spacing")
                value: SettingsData.settingsCardIconTextSpacing
                minimum: 4
                maximum: 32
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsCardIconTextSpacing", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardIconTextSpacing", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardBorderWidth"
                text: I18n.tr("Border Width")
                value: SettingsData.settingsCardBorderWidth
                minimum: 0
                maximum: 8
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 1
                onSliderValueChanged: v => SettingsData.set("settingsCardBorderWidth", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardBorderWidth", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardOpacity"
                text: I18n.tr("Card Opacity")
                value: SettingsData.settingsCardOpacity * 100
                minimum: 0
                maximum: 100
                showInlineValue: true
                unit: "%"
                step: 5
                defaultValue: 100
                onSliderValueChanged: v => SettingsData.set("settingsCardOpacity", v / 100)
                onSliderDragFinished: v => SettingsData.set("settingsCardOpacity", v / 100)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Text and Icons") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardTitleFontSize"
                text: I18n.tr("Title Size")
                value: SettingsData.settingsCardTitleFontSize
                minimum: 10
                maximum: 32
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 16
                onSliderValueChanged: v => SettingsData.set("settingsCardTitleFontSize", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardTitleFontSize", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardTextFontSize"
                text: I18n.tr("Body Text Size")
                value: SettingsData.settingsCardTextFontSize
                minimum: 10
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsCardTextFontSize", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardTextFontSize", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsCardIconSize"
                text: I18n.tr("Icon Size")
                value: SettingsData.settingsCardIconSize
                minimum: 16
                maximum: 48
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 24
                onSliderValueChanged: v => SettingsData.set("settingsCardIconSize", v)
                onSliderDragFinished: v => SettingsData.set("settingsCardIconSize", v)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Colors") }

            ColorRow {
                settingKey: "settingsCardBgColor"
                label: I18n.tr("Background")
                fallback: Theme.floatingWindowNestedSurface
            }

            ColorRow {
                settingKey: "settingsCardBorderColor"
                label: I18n.tr("Border")
                fallback: Theme.outlineMedium
            }

            ColorRow {
                settingKey: "settingsCardTitleColor"
                label: I18n.tr("Title")
                fallback: Theme.surfaceText
            }

            ColorRow {
                settingKey: "settingsCardTextColor"
                label: I18n.tr("Body Text")
                fallback: Theme.surfaceText
            }

            ColorRow {
                settingKey: "settingsCardIconColor"
                label: I18n.tr("Icon")
                fallback: Theme.primary
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Navigation Cards") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "cards"]
                settingKey: "settingsNavCardDisabledOpacity"
                text: I18n.tr("Disabled Opacity")
                value: SettingsData.settingsNavCardDisabledOpacity * 100
                minimum: 0
                maximum: 100
                showInlineValue: true
                unit: "%"
                step: 5
                defaultValue: 50
                onSliderValueChanged: v => SettingsData.set("settingsNavCardDisabledOpacity", v / 100)
                onSliderDragFinished: v => SettingsData.set("settingsNavCardDisabledOpacity", v / 100)
            }

            ColorRow {
                settingKey: "settingsNavCardHoverBg"
                label: I18n.tr("Hover Background")
                fallback: Theme.surfaceText
            }

            ColorRow {
                settingKey: "settingsNavCardPressedBg"
                label: I18n.tr("Pressed Background")
                fallback: Theme.surfaceText
            }

            ColorRow {
                settingKey: "settingsNavCardSelectedBg"
                label: I18n.tr("Selected Background")
                fallback: Theme.buttonBg
            }
        }
    }

    property Component buttonsContent: Component {
        SettingsCard {
            // Keep the editor usable even when card opacity is zero.
            opacity: 1
            settingKey: "settings_interface_buttons"
            tags: ["settings", "interface", "buttons", "appearance"]

            SectionTitle { text: I18n.tr("Buttons") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonRadius"
                text: I18n.tr("Corner Radius")
                value: SettingsData.settingsButtonRadius
                minimum: 0
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsButtonRadius", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonRadius", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonHeight"
                text: I18n.tr("Button Height")
                value: SettingsData.settingsButtonHeight
                minimum: 24
                maximum: 64
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 40
                onSliderValueChanged: v => SettingsData.set("settingsButtonHeight", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonHeight", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonPaddingH"
                text: I18n.tr("Horizontal Padding")
                value: SettingsData.settingsButtonPaddingH
                minimum: 4
                maximum: 48
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 16
                onSliderValueChanged: v => SettingsData.set("settingsButtonPaddingH", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonPaddingH", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonPaddingV"
                text: I18n.tr("Vertical Padding")
                description: I18n.tr("Fixed-height buttons keep their content centered.")
                value: SettingsData.settingsButtonPaddingV
                minimum: 4
                maximum: 48
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 16
                onSliderValueChanged: v => SettingsData.set("settingsButtonPaddingV", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonPaddingV", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonIconSpacing"
                text: I18n.tr("Icon and Text Spacing")
                value: SettingsData.settingsButtonIconSpacing
                minimum: 0
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 8
                onSliderValueChanged: v => SettingsData.set("settingsButtonIconSpacing", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonIconSpacing", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonFontSize"
                text: I18n.tr("Font Size")
                value: SettingsData.settingsButtonFontSize
                minimum: 10
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 14
                onSliderValueChanged: v => SettingsData.set("settingsButtonFontSize", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonFontSize", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonFontWeight"
                text: I18n.tr("Font Weight")
                value: SettingsData.settingsButtonFontWeight
                minimum: 50
                maximum: 900
                showInlineValue: true
                unit: ""
                step: 50
                defaultValue: 400
                onSliderValueChanged: v => SettingsData.set("settingsButtonFontWeight", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonFontWeight", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonIconSize"
                text: I18n.tr("Icon Size")
                value: SettingsData.settingsButtonIconSize
                minimum: 12
                maximum: 32
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 16
                onSliderValueChanged: v => SettingsData.set("settingsButtonIconSize", v)
                onSliderDragFinished: v => SettingsData.set("settingsButtonIconSize", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsButtonOpacity"
                text: I18n.tr("Button Opacity")
                value: SettingsData.settingsButtonOpacity * 100
                minimum: 0
                maximum: 100
                showInlineValue: true
                unit: "%"
                step: 5
                defaultValue: 100
                onSliderValueChanged: v => SettingsData.set("settingsButtonOpacity", v / 100)
                onSliderDragFinished: v => SettingsData.set("settingsButtonOpacity", v / 100)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Button Colors") }

            ColorRow {
                settingKey: "settingsButtonBgColor"
                label: I18n.tr("Background")
                fallback: DC.Style.buttonBg
            }

            ColorRow {
                settingKey: "settingsButtonTextColor"
                label: I18n.tr("Text")
                fallback: DC.Style.buttonText
            }

            ColorRow {
                settingKey: "settingsButtonIconColor"
                label: I18n.tr("Icon")
                fallback: DC.Style.buttonText
            }

            ColorRow {
                settingKey: "settingsButtonBorderColor"
                label: I18n.tr("Border")
                fallback: "transparent"
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Toggles") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsToggleRadius"
                text: I18n.tr("Corner Radius")
                value: SettingsData.settingsToggleRadius >= 0 ? SettingsData.settingsToggleRadius : Theme.cornerRadius
                minimum: 0
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsToggleRadius", v)
                onSliderDragFinished: v => SettingsData.set("settingsToggleRadius", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsToggleWidth"
                text: I18n.tr("Track Width")
                value: SettingsData.settingsToggleWidth
                minimum: 20
                maximum: 80
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 52
                onSliderValueChanged: v => SettingsData.set("settingsToggleWidth", v)
                onSliderDragFinished: v => SettingsData.set("settingsToggleWidth", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsToggleHeight"
                text: I18n.tr("Track Height")
                value: SettingsData.settingsToggleHeight
                minimum: 20
                maximum: 64
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 30
                onSliderValueChanged: v => SettingsData.set("settingsToggleHeight", v)
                onSliderDragFinished: v => SettingsData.set("settingsToggleHeight", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "buttons"]
                settingKey: "settingsToggleOpacity"
                text: I18n.tr("Toggle Opacity")
                value: SettingsData.settingsToggleOpacity * 100
                minimum: 0
                maximum: 100
                showInlineValue: true
                unit: "%"
                step: 5
                defaultValue: 100
                onSliderValueChanged: v => SettingsData.set("settingsToggleOpacity", v / 100)
                onSliderDragFinished: v => SettingsData.set("settingsToggleOpacity", v / 100)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Toggle Colors") }

            ColorRow {
                settingKey: "settingsToggleTrackColorOn"
                label: I18n.tr("Track when On")
                fallback: DC.Style.primary
            }

            ColorRow {
                settingKey: "settingsToggleTrackColorOff"
                label: I18n.tr("Track when Off")
                fallback: DC.Style.surfaceVariantAlpha
            }

            ColorRow {
                settingKey: "settingsToggleThumbColorOn"
                label: I18n.tr("Thumb when On")
                fallback: DC.Style.surface
            }

            ColorRow {
                settingKey: "settingsToggleThumbColorOff"
                label: I18n.tr("Thumb when Off")
                fallback: DC.Style.outline
            }

            ColorRow {
                settingKey: "settingsToggleTextColor"
                label: I18n.tr("Label")
                fallback: Theme.surfaceText
            }

            ColorRow {
                settingKey: "settingsToggleBorderColor"
                label: I18n.tr("Border")
                fallback: DC.Style.outline
            }
        }
    }

    property Component sidebarContent: Component {
        SettingsCard {
            // Keep the editor usable even when card opacity is zero.
            opacity: 1
            settingKey: "settings_interface_sidebar"
            tags: ["settings", "interface", "sidebar", "appearance"]

            SectionTitle { text: I18n.tr("Layout") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarWidth"
                text: I18n.tr("Sidebar Width")
                description: I18n.tr("The sidebar can expand to fit its labels.")
                value: SettingsData.settingsSidebarWidth
                minimum: 200
                maximum: 400
                showInlineValue: true
                unit: " px"
                step: 10
                defaultValue: 270
                onSliderValueChanged: v => SettingsData.set("settingsSidebarWidth", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarWidth", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarPaddingH"
                text: I18n.tr("Horizontal Padding")
                value: SettingsData.settingsSidebarPaddingH
                minimum: 0
                maximum: 32
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 8
                onSliderValueChanged: v => SettingsData.set("settingsSidebarPaddingH", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarPaddingH", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarPaddingV"
                text: I18n.tr("Vertical Padding")
                value: SettingsData.settingsSidebarPaddingV
                minimum: 0
                maximum: 48
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsSidebarPaddingV", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarPaddingV", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarSpacing"
                text: I18n.tr("Item Spacing")
                value: SettingsData.settingsSidebarSpacing
                minimum: 0
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 2
                onSliderValueChanged: v => SettingsData.set("settingsSidebarSpacing", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarSpacing", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarRadius"
                text: I18n.tr("Corner Radius")
                value: SettingsData.settingsSidebarRadius
                minimum: 0
                maximum: 40
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 12
                onSliderValueChanged: v => SettingsData.set("settingsSidebarRadius", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarRadius", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarBorderWidth"
                text: I18n.tr("Border Width")
                value: SettingsData.settingsSidebarBorderWidth
                minimum: 0
                maximum: 8
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 1
                onSliderValueChanged: v => SettingsData.set("settingsSidebarBorderWidth", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarBorderWidth", v)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Navigation Items") }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarItemHeightCat"
                text: I18n.tr("Category Height")
                value: SettingsData.settingsSidebarItemHeightCat
                minimum: 24
                maximum: 80
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 40
                onSliderValueChanged: v => SettingsData.set("settingsSidebarItemHeightCat", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarItemHeightCat", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarIconSizeCat"
                text: I18n.tr("Category Icon Size")
                value: SettingsData.settingsSidebarIconSizeCat
                minimum: 16
                maximum: 40
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 24
                onSliderValueChanged: v => SettingsData.set("settingsSidebarIconSizeCat", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarIconSizeCat", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarItemHeightChild"
                text: I18n.tr("Subitem Height")
                value: SettingsData.settingsSidebarItemHeightChild
                minimum: 20
                maximum: 64
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 32
                onSliderValueChanged: v => SettingsData.set("settingsSidebarItemHeightChild", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarItemHeightChild", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarIconSizeChild"
                text: I18n.tr("Subitem Icon Size")
                value: SettingsData.settingsSidebarIconSizeChild
                minimum: 12
                maximum: 32
                showInlineValue: true
                unit: " px"
                step: 2
                defaultValue: 20
                onSliderValueChanged: v => SettingsData.set("settingsSidebarIconSizeChild", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarIconSizeChild", v)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Typography") }

            SettingsFontDropdownRow {
                text: I18n.tr("Font Family")
                currentFont: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : ""
                onFontSelected: family => SettingsData.set("settingsSidebarFontFamily", family !== "" ? family : "default")
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarFontSize"
                text: I18n.tr("Font Size")
                value: SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : Theme.fontSizeMedium
                minimum: 10
                maximum: 24
                showInlineValue: true
                unit: " px"
                step: 1
                defaultValue: 14
                onSliderValueChanged: v => SettingsData.set("settingsSidebarFontSize", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarFontSize", v)
            }

            SettingsSliderRow {
                tab: "settings_window"
                tags: ["settings", "interface", "sidebar"]
                settingKey: "settingsSidebarFontWeight"
                text: I18n.tr("Font Weight")
                value: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
                minimum: 50
                maximum: 900
                showInlineValue: true
                unit: ""
                step: 50
                defaultValue: 400
                onSliderValueChanged: v => SettingsData.set("settingsSidebarFontWeight", v)
                onSliderDragFinished: v => SettingsData.set("settingsSidebarFontWeight", v)
            }

            SettingsDivider {}

            SectionTitle { text: I18n.tr("Colors") }

            ColorRow {
                settingKey: "settingsSidebarBgColor"
                label: I18n.tr("Background")
                fallback: Theme.floatingWindowSurfaceHigh
            }

            ColorRow {
                settingKey: "settingsSidebarFontColor"
                label: I18n.tr("Text")
                fallback: Theme.surfaceText
            }

            ColorRow {
                settingKey: "settingsSidebarBorderColor"
                label: I18n.tr("Border")
                fallback: Theme.outlineMedium
            }
        }
    }

    property Component hubContent: Component {
        Column {
            id: hubNavigationColumn
            width: parent.width
            spacing: Theme.spacingS

            SettingsNavCard {
                width: parent.width
                iconName: "tune"
                title: I18n.tr("Cards")
                description: I18n.tr("Layout, colors, and navigation states")
                onClicked: root.parentModal?.openAppearanceSubPage("settings_interface_cards")
            }

            SettingsNavCard {
                width: parent.width
                iconName: "smart_button"
                title: I18n.tr("Buttons")
                description: I18n.tr("Button Styles and Toggle Switches")
                onClicked: root.parentModal?.openAppearanceSubPage("settings_interface_buttons")
            }

            SettingsNavCard {
                width: parent.width
                iconName: "view_sidebar"
                title: I18n.tr("Sidebar")
                description: I18n.tr("Navigation, typography, and colors")
                onClicked: root.parentModal?.openAppearanceSubPage("settings_interface_sidebar")
            }

            SettingsCard {
                title: I18n.tr("Window")
                iconName: "web_asset"

                SettingsToggleRow {
                    tab: "settings_window"
                    settingKey: "settingsShowScrollbar"
                    text: I18n.tr("Show content scrollbar")
                    checked: SettingsData.settingsShowScrollbar
                    onToggled: enabled => SettingsData.set("settingsShowScrollbar", enabled)
                }

                SettingsToggleRow {
                    tab: "settings_window"
                    settingKey: "settingsShowSidebarScrollbar"
                    text: I18n.tr("Show sidebar scrollbar")
                    checked: SettingsData.settingsShowSidebarScrollbar
                    onToggled: enabled => SettingsData.set("settingsShowSidebarScrollbar", enabled)
                }

                SettingsToggleRow {
                    tab: "settings_window"
                    settingKey: "settingsShowMaximizeButton"
                    text: I18n.tr("Show maximize button")
                    description: I18n.tr("Available when the window manager supports maximizing.")
                    checked: SettingsData.settingsShowMaximizeButton
                    onToggled: enabled => SettingsData.set("settingsShowMaximizeButton", enabled)
                }
            }
        }
    }

    property Component cardsPreviewContent: Component {
        Column {
            width: Math.max(Theme.spacingXL * 18, previewPanel.innerWidth)
            spacing: Theme.spacingS

            SettingsCardPreview { width: parent.width }
            SettingsNavCardPreview { width: parent.width }
        }
    }

    property Component buttonsPreviewContent: Component {
        Column {
            spacing: Theme.spacingS

            SettingsButtonPreview { anchors.horizontalCenter: parent.horizontalCenter }
            SettingsTogglePreview { anchors.horizontalCenter: parent.horizontalCenter }
        }
    }

    property Component sidebarPreviewContent: Component {
        SettingsSidebarPreview {}
    }

    readonly property Component activeControlsContent: {
        if (root.page === "settings_window") return hubContent
        if (root.page === "settings_interface_cards") return cardsContent
        if (root.page === "settings_interface_buttons") return buttonsContent
        if (root.page === "settings_interface_sidebar") return sidebarContent
        return null
    }

    readonly property Component activePreviewContent: {
        if (root.page === "settings_interface_cards") return cardsPreviewContent
        if (root.page === "settings_interface_buttons") return buttonsPreviewContent
        if (root.page === "settings_interface_sidebar") return sidebarPreviewContent
        return null
    }

    readonly property string interfaceSubPageTitle: {
        if (root.page === "settings_interface_cards") return I18n.tr("Cards")
        if (root.page === "settings_interface_buttons") return I18n.tr("Buttons")
        if (root.page === "settings_interface_sidebar") return I18n.tr("Sidebar")
        return I18n.tr("Settings Interface")
    }

    Column {
        id: headerColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingS
        visible: root.page !== ""
        height: visible ? implicitHeight : 0

        Row {
            width: parent.width
            spacing: Theme.spacingM
            visible: root.page !== ""

            DankActionButton {
                iconName: I18n.isRtl ? "chevron_right" : "chevron_left"
                iconSize: Theme.iconSize
                iconColor: Theme.surfaceText
                buttonSize: 36
                abBgColor: SettingsData.settingsButtonBgColor
                abIconColor: SettingsData.settingsButtonIconColor
                abSizeOverride: SettingsData.settingsButtonHeight
                abRadiusOverride: SettingsData.settingsButtonRadius
                anchors.verticalCenter: parent.verticalCenter
                onClicked: {
                    if (root.isHub)
                        root.parentModal?.goBackAppearanceHub()
                    else
                        root.parentModal?.goBackSettingsInterfaceHub()
                }
            }

            StyledText {
                text: root.interfaceSubPageTitle
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Medium
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // Only the editor scrolls. Fit the whole sample in the available space
    // without changing its settings or creating a second copy on resize.
    Rectangle {
        id: previewPanel

        readonly property real innerWidth: Math.max(0, width - Theme.spacingM * 2)
        readonly property real maxHeight: Math.max(0, (root.height - headerColumn.height) * 0.42)
        readonly property real chromeHeight: previewTitle.height + Theme.spacingS * 3

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerColumn.bottom
        anchors.topMargin: visible ? Theme.spacingM : 0
        visible: root.activePreviewContent !== null
        height: visible ? chromeHeight + previewLoader.height * previewLoader.scale : 0
        color: Theme.surfaceContainer
        radius: Theme.cornerRadius
        border.color: Theme.outlineMedium

        StyledText {
            id: previewTitle
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Theme.spacingS
            text: I18n.tr("Preview")
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            color: Theme.surfaceVariantText
        }

        Loader {
            id: previewLoader

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: previewTitle.bottom
            anchors.topMargin: Theme.spacingS
            sourceComponent: root.activePreviewContent
            transformOrigin: Item.Top
            scale: Math.max(0, Math.min(1, previewPanel.innerWidth / Math.max(1, width),
                                        (previewPanel.maxHeight - previewPanel.chromeHeight) / Math.max(1, height)))
        }
    }

    DankFlickable {
        id: controlsFlickable
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: previewPanel.bottom
        anchors.topMargin: Theme.spacingM
        anchors.bottom: parent.bottom
        clip: true
        contentHeight: controlsLoader.height + Theme.spacingL
        contentWidth: width
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Loader {
            id: controlsLoader
            width: controlsFlickable.width
            sourceComponent: root.activeControlsContent
            onLoaded: {
                controlsFlickable.cancelFlick();
                controlsFlickable.contentY = 0;
            }
        }
    }
}
