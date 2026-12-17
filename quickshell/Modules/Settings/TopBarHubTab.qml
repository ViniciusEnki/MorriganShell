import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    property var parentModal: null

    property string selectedBarId: SettingsUiState.selectedBarId

    onSelectedBarIdChanged: {
        if (SettingsUiState.selectedBarId !== selectedBarId)
            SettingsUiState.selectedBarId = selectedBarId;
    }

    Connections {
        target: SettingsUiState

        function onSelectedBarIdChanged() {
            if (root.selectedBarId !== SettingsUiState.selectedBarId)
                root.selectedBarId = SettingsUiState.selectedBarId;
        }
    }

    readonly property var selectedBarConfig: {
        SettingsData.barConfigs;
        SettingsUiState.selectedBarId;
        const index = SettingsData.barConfigs.findIndex(cfg => cfg.id === selectedBarId);
        return index !== -1 ? SettingsData.barConfigs[index] : SettingsData.barConfigs[0];
    }

    readonly property bool selectedBarIsIsland: {
        SettingsData.barConfigs;
        SettingsUiState.selectedBarId;
        return SettingsData.isIslandBarConfig(root.selectedBarConfig);
    }

    // True when no bar configuration is enabled (zero enabled bars).
    // Includes an empty barConfigs collection consistently with the zero-enabled condition.
    readonly property bool allBarsDisabled: {
        SettingsData.barConfigs;
        !(SettingsData.barConfigs || []).some(cfg => cfg && cfg.enabled);
    }

    function createNewBar() {
        if (SettingsData.barConfigs.length >= 4)
            return;
        let defaultBar = SettingsData.getBarConfig("default");
        if (!defaultBar) {
            // No "default" bar exists yet (e.g. the first bar created from an empty
            // barConfigs list). Use neutral fallback defaults so the user can still
            // add the first bar through the UI instead of being stuck at zero bars.
            // This does not auto-create a bar; it only enables the user's explicit
            // Add Bar action.
            defaultBar = {
                position: SettingsData.Position.Top,
                screenPreferences: [],
                showOnLastDisplay: false,
                leftWidgets: [],
                centerWidgets: [],
                rightWidgets: [],
                spacing: 4,
                innerPadding: 4,
                barLengthPadding: 0,
                bottomGap: 0,
                attachToScreenEdge: false,
                transparency: 1.0,
                widgetTransparency: 1.0,
                squareCorners: false,
                noBackground: false,
                gothCornersEnabled: false,
                gothCornerRadiusValue: 12,
                borderEnabled: false,
                borderColor: "surfaceText",
                borderOpacity: 1.0,
                borderThickness: 1,
                widgetOutlineEnabled: false,
                widgetOutlineColor: "primary",
                widgetOutlineOpacity: 1.0,
                widgetOutlineThickness: 1,
                widgetPadding: 8,
                maximizeWidgetIcons: false,
                maximizeWidgetText: false,
                removeWidgetPadding: false,
                fontScale: 1.0,
                iconScale: 1.0,
                autoHide: false,
                autoHideStrict: false,
                autoHideDelay: 250,
                showOnWindowsOpen: false,
                openOnOverview: false,
                visible: true,
                popupGapsAuto: true,
                popupGapsManual: 4,
                maximizeDetection: true,
                useOverlayLayer: false,
                scrollEnabled: true,
                scrollXBehavior: "column",
                scrollYBehavior: "workspace",
                hoverPopouts: false,
                hoverPopoutDelay: 150,
                shadowIntensity: 0,
                shadowOpacity: 60,
                shadowDirectionMode: "inherit",
                shadowDirection: "top",
                shadowColorMode: "default",
                shadowCustomColor: "#000000"
            };
        }
        const newId = "bar" + Date.now();
        const newBar = {
            id: newId,
            name: "Bar " + (SettingsData.barConfigs.length + 1),
            layout: "standard",
            enabled: true,
            position: defaultBar.position ?? SettingsData.Position.Top,
            screenPreferences: ["all"],
            showOnLastDisplay: false,
            leftWidgets: defaultBar.leftWidgets || [],
            centerWidgets: defaultBar.centerWidgets || [],
            rightWidgets: defaultBar.rightWidgets || [],
            spacing: defaultBar.spacing ?? 4,
            innerPadding: defaultBar.innerPadding ?? 4,
            barLengthPadding: defaultBar.barLengthPadding ?? 0,
            bottomGap: defaultBar.bottomGap ?? 0,
            attachToScreenEdge: defaultBar.attachToScreenEdge ?? false,
            transparency: defaultBar.transparency ?? 1.0,
            widgetTransparency: defaultBar.widgetTransparency ?? 1.0,
            squareCorners: defaultBar.squareCorners ?? false,
            noBackground: defaultBar.noBackground ?? false,
            gothCornersEnabled: defaultBar.gothCornersEnabled ?? false,
            gothCornerRadiusOverride: defaultBar.gothCornerRadiusOverride ?? false,
            gothCornerRadiusValue: defaultBar.gothCornerRadiusValue ?? 12,
            borderEnabled: defaultBar.borderEnabled ?? false,
            borderColor: defaultBar.borderColor || "surfaceText",
            borderOpacity: defaultBar.borderOpacity ?? 1.0,
            borderThickness: defaultBar.borderThickness ?? 1,
            widgetOutlineEnabled: defaultBar.widgetOutlineEnabled ?? false,
            widgetOutlineColor: defaultBar.widgetOutlineColor || "primary",
            widgetOutlineOpacity: defaultBar.widgetOutlineOpacity ?? 1.0,
            widgetOutlineThickness: defaultBar.widgetOutlineThickness ?? 1,
            widgetPadding: defaultBar.widgetPadding ?? 8,
            maximizeWidgetIcons: defaultBar.maximizeWidgetIcons ?? false,
            maximizeWidgetText: defaultBar.maximizeWidgetText ?? false,
            removeWidgetPadding: defaultBar.removeWidgetPadding ?? false,
            fontScale: defaultBar.fontScale ?? 1.0,
            iconScale: defaultBar.iconScale ?? 1.0,
            autoHide: defaultBar.autoHide ?? false,
            autoHideStrict: defaultBar.autoHideStrict ?? false,
            autoHideDelay: defaultBar.autoHideDelay ?? 250,
            showOnWindowsOpen: defaultBar.showOnWindowsOpen ?? false,
            openOnOverview: defaultBar.openOnOverview ?? false,
            visible: defaultBar.visible ?? true,
            popupGapsAuto: defaultBar.popupGapsAuto ?? true,
            popupGapsManual: defaultBar.popupGapsManual ?? 4,
            maximizeDetection: defaultBar.maximizeDetection ?? true,
            useOverlayLayer: defaultBar.useOverlayLayer ?? false,
            scrollEnabled: defaultBar.scrollEnabled ?? true,
            scrollXBehavior: defaultBar.scrollXBehavior ?? "column",
            scrollYBehavior: defaultBar.scrollYBehavior ?? "workspace",
            hoverPopouts: defaultBar.hoverPopouts ?? false,
            hoverPopoutDelay: defaultBar.hoverPopoutDelay ?? 150,
            shadowIntensity: defaultBar.shadowIntensity ?? 0,
            shadowOpacity: defaultBar.shadowOpacity ?? 60,
            shadowDirectionMode: defaultBar.shadowDirectionMode ?? "inherit",
            shadowDirection: defaultBar.shadowDirection ?? "top",
            shadowColorMode: defaultBar.shadowColorMode ?? "default",
            shadowCustomColor: defaultBar.shadowCustomColor ?? "#000000"
        };
        SettingsData.addBarConfig(newBar);
        selectedBarId = newId;
    }

    function deleteBar(barId) {
        if (barId === "default")
            return;
        if (SettingsData.getBarKindConfigs().length <= 1 && !SettingsData.isIslandBarConfig(SettingsData.getBarConfig(barId)))
            return;
        SettingsData.deleteBarConfig(barId);
        selectedBarId = "default";
    }

    function toggleBarEnabled(barId) {
        const config = SettingsData.getBarConfig(barId);
        if (!config)
            return;
        SettingsData.updateBarConfig(barId, {
            enabled: !config.enabled
        });
    }

    DankFlickable {
        anchors.fill: parent
        clip: true
        contentHeight: mainColumn.height + Theme.spacingXL
        contentWidth: width
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Column {
            id: mainColumn
            width: parent.width
            spacing: Theme.spacingL

                    Row {
                        width: parent.width
                        spacing: Theme.spacingM

                        DankIcon {
                            name: "toolbar"
                            size: Theme.iconSize
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            width: parent.width - Theme.iconSize - Theme.spacingM
                            spacing: Theme.spacingXS
                            anchors.verticalCenter: parent.verticalCenter

                            StyledText {
                                text: I18n.tr("TopBar")
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                width: parent.width
                            }

                            StyledText {
                                text: I18n.tr("Configure the top bar, widgets, workspaces, and related surfaces")
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                                wrapMode: Text.WordWrap
                                width: parent.width
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.outline
                        opacity: 0.15
                    }

                    // Disclaimer shown when every bar configuration is disabled.
                    StyledRect {
                        width: parent.width
                        height: disclaimerContent.implicitHeight + Theme.spacingL * 2
                    
                        radius: Theme.cornerRadius
                        color: Theme.withAlpha(Theme.warning, 0.10)
                        border.color: Theme.withAlpha(Theme.warning, 0.25)
                        border.width: 1
                    
                        visible: root.allBarsDisabled
                    
                        Column {
                            id: disclaimerContent
                    
                            anchors.top: parent.top
                            anchors.topMargin: Theme.spacingL
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spacingL
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spacingL
                    
                            spacing: Theme.spacingM
                    
                            // Warning message
                            RowLayout {
                                width: parent.width
                                spacing: Theme.spacingM
                    
                                // Eye icon with subtle circular background
                                Rectangle {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40
                                    Layout.minimumWidth: 40
                                    Layout.maximumWidth: 40
                                    Layout.alignment: Qt.AlignVCenter
                    
                                    radius: Theme.cornerRadius
                                    color: Theme.withAlpha(Theme.warning, 0.13)
                    
                                    DankIcon {
                                        anchors.centerIn: parent
                                        name: "visibility_off"
                                        size: Theme.iconSize
                                        color: Theme.warning
                                    }
                                }
                    
                                // Warning text
                                Column {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                    
                                    spacing: Theme.spacingS
                    
                                    StyledText {
                                        text: I18n.tr("No bars are enabled")
                                        width: parent.width
                    
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Medium
                                        color: Theme.warning
                    
                                        horizontalAlignment: Text.AlignLeft
                                        wrapMode: Text.WordWrap
                                    }
                    
                                    StyledText {
                                        text: I18n.tr("With all bars disabled, on-screen controls and settings are harder to reach. Run the command below in a terminal to reopen TopBar settings.")
                    
                                        width: parent.width
                    
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: Theme.surfaceVariantText
                    
                                        horizontalAlignment: Text.AlignLeft
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }
                    
                            // Recovery command field — aligned with the outer card padding
                            Rectangle {
                                width: parent.width
                                height: commandFieldContent.implicitHeight + Theme.spacingS * 2
                    
                                radius: Theme.cornerRadius
                                color: Theme.withAlpha(Theme.surfaceText, 0.06)
                                border.color: Theme.withAlpha(Theme.surfaceText, 0.12)
                                border.width: 1
                    
                                Column {
                                    id: commandFieldContent
                    
                                    anchors.top: parent.top
                                    anchors.topMargin: Theme.spacingS
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.spacingS
                                    anchors.right: parent.right
                                    anchors.rightMargin: Theme.spacingS
                    
                                    RowLayout {
                                        width: parent.width
                                        spacing: Theme.spacingS
                    
                                        DankIcon {
                                            name: "terminal"
                                            size: Theme.iconSize
                                            color: Theme.surfaceVariantText
                    
                                            Layout.alignment: Qt.AlignVCenter
                                        }
                    
                                        StyledText {
                                            text: "dms ipc call settings openWith topbar"
                    
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.family: Theme.monoFontFamily
                                            color: Theme.surfaceText
                    
                                            wrapMode: Text.WordWrap
                                            horizontalAlignment: Text.AlignLeft
                    
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                        }
                    
                                        SettingsButton {
                                            iconName: "content_copy"
                                            backgroundColor: "transparent"
                                            textColor: Theme.surfaceVariantText
                                            buttonHeight: 28
                                            horizontalPadding: 4
                    
                                            Layout.alignment: Qt.AlignVCenter
                    
                                            onClicked: {
                                                Quickshell.execDetached([
                                                    "dms",
                                                    "cl",
                                                    "copy",
                                                    "dms ipc call settings openWith topbar"
                                                ]);
                    
                                                ToastService.showInfo(
                                                    I18n.tr("Copied to clipboard")
                                                );
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    
                    // Pill 1: Configurations
                    SettingsCard {
                        width: parent.width
                        title: I18n.tr("Configurations")
                        iconName: "toolbar"
                        settingKey: "barConfigurations"
                        tags: ["configurations", "bars", "standard", "frame", "island", "mode", "bar"]

                        headerActions: [
                            DankActionButton {
                                iconName: "add"
                                iconSize: 20
                                iconColor: Theme.primary
                                visible: SettingsData.barConfigs.length < 4
                                onClicked: root.createNewBar()
                            }
                        ]

                        Column {
                            width: parent.width
                            spacing: Theme.spacingM

                            Repeater {
                                model: SettingsData.barConfigs

                                Rectangle {
                                    id: barCard
                                    required property var modelData
                                    required property int index

                                    width: parent.width
                                    height: barCardContent.implicitHeight + Theme.spacingM * 2
                                    radius: Theme.cornerRadius
                                    color: root.selectedBarId === modelData.id ? Theme.withAlpha(Theme.primary, 0.15) : Theme.surfaceVariant
                                    border.width: root.selectedBarId === modelData.id ? 2 : 0
                                    border.color: Theme.primary

                                    RowLayout {
                                        id: barCardContent
                                        width: parent.width - Theme.spacingM * 2
                                        anchors.centerIn: parent
                                        spacing: Theme.spacingM

                                        Rectangle {
                                            Layout.preferredWidth: 40
                                            Layout.preferredHeight: 40
                                            radius: 20
                                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.12)
                                            Layout.alignment: Qt.AlignVCenter

                                            DankIcon {
                                                anchors.centerIn: parent
                                                name: {
                                                    const cfg = SettingsData.getBarConfig(barCard.modelData.id);
                                                    if (cfg && cfg.island === true)
                                                        return "view_in_ar";
                                                    if (SettingsData.frameEnabled)
                                                        return "frame_source";
                                                    return "lan";
                                                }
                                                size: Theme.iconSize
                                                color: Theme.primary
                                            }
                                        }

                                        ColumnLayout {
                                            id: barInfoColumn
                                            Layout.fillWidth: true
                                            spacing: Theme.spacingXS / 2

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: Theme.spacingS

                                                StyledText {
                                                    text: barCard.modelData.name || "Bar " + (barCard.index + 1)
                                                    font.pixelSize: Theme.fontSizeMedium
                                                    font.weight: Font.Medium
                                                    color: Theme.surfaceText
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    horizontalAlignment: Text.AlignLeft
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: Theme.spacingS

                                                StyledText {
                                                    text: {
                                                        SettingsData.barConfigs;
                                                        const cfg = SettingsData.getBarConfig(barCard.modelData.id);
                                                        switch (cfg?.position ?? SettingsData.Position.Top) {
                                                        case SettingsData.Position.Top:
                                                            return I18n.tr("Top");
                                                        case SettingsData.Position.Bottom:
                                                            return I18n.tr("Bottom");
                                                        case SettingsData.Position.Left:
                                                            return I18n.tr("Left");
                                                        case SettingsData.Position.Right:
                                                            return I18n.tr("Right");
                                                        default:
                                                            return I18n.tr("Top");
                                                        }
                                                    }
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    color: Theme.surfaceVariantText
                                                    horizontalAlignment: Text.AlignLeft
                                                }

                                                StyledText {
                                                    text: "•"
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    color: Theme.surfaceVariantText
                                                    horizontalAlignment: Text.AlignLeft
                                                }

                                                StyledText {
                                                    text: {
                                                        SettingsData.barConfigs;
                                                        const cfg = SettingsData.getBarConfig(barCard.modelData.id);
                                                        const prefs = cfg?.screenPreferences || ["all"];
                                                        if (prefs.includes("all") || (typeof prefs[0] === "string" && prefs[0] === "all"))
                                                            return I18n.tr("All displays");
                                                        return prefs.length === 1 ? I18n.tr("%1 display").arg(prefs.length) : I18n.tr("%1 displays").arg(prefs.length);
                                                    }
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    color: Theme.surfaceVariantText
                                                    horizontalAlignment: Text.AlignLeft
                                                }

                                                StyledText {
                                                    text: "•"
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    color: Theme.surfaceVariantText
                                                    horizontalAlignment: Text.AlignLeft
                                                }

                                                StyledText {
                                                    text: {
                                                        SettingsData.barConfigs;
                                                        const cfg = SettingsData.getBarConfig(barCard.modelData.id);
                                                        const left = cfg?.leftWidgets?.length || 0;
                                                        const center = SettingsData.isIslandBarConfig(cfg) ? 0 : (cfg?.centerWidgets?.length || 0);
                                                        const right = cfg?.rightWidgets?.length || 0;
                                                        return I18n.tr("%1 widgets").replace("%1", left + center + right);
                                                    }
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    color: Theme.surfaceVariantText
                                                    horizontalAlignment: Text.AlignLeft
                                                }

                                                StyledText {
                                                    text: "•"
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    color: Theme.surfaceVariantText
                                                    horizontalAlignment: Text.AlignLeft
                                                    visible: SettingsData.isIslandBarConfig(barCard.modelData)
                                                }

                                                StyledText {
                                                    text: I18n.tr("Island")
                                                    font.pixelSize: Theme.fontSizeSmall
                                                    font.weight: Font.Medium
                                                    color: Theme.primary
                                                    horizontalAlignment: Text.AlignLeft
                                                    visible: SettingsData.isIslandBarConfig(barCard.modelData)
                                            }

                                    }
                                    }

                                        DankToggle {
                                            checked: barCard.modelData.enabled
                                            Layout.alignment: Qt.AlignVCenter
                                            onToggled: checked => root.toggleBarEnabled(barCard.modelData.id)
                                        }

                                        DankActionButton {
                                            id: deleteBtn
                                            buttonSize: 32
                                            iconName: "delete"
                                            iconSize: 16
                                            backgroundColor: Theme.withAlpha(Theme.error, 0.15)
                                            iconColor: Theme.error
                                            visible: barCard.modelData.id !== "default"
                                            enabled: SettingsData.getBarKindConfigs().length > 1 || SettingsData.isIslandBarConfig(barCard.modelData)
                                            Layout.alignment: Qt.AlignVCenter
                                            onClicked: root.deleteBar(barCard.modelData.id)
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        z: -1
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectedBarId = barCard.modelData.id
                                    }

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.shortDuration
                                            easing.type: Theme.standardEasing
                                        }
                                    }

                                    Behavior on border.width {
                                        NumberAnimation {
                                            duration: Theme.shortDuration
                                            easing.type: Theme.standardEasing
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theme.outline
                                opacity: 0.15
                            }

                            SettingsLayoutPicker {}
                        }
                    }

                    // Pill 3: Additional Settings (navigation entries, vertically stacked)
                    SettingsCard {
                        width: parent.width
                        title: I18n.tr("Additional Settings")
                        iconName: "list"
                        settingKey: "barNavigation"
                        tags: ["navigation", "topbar"]

                        Column {
                            width: parent.width
                            spacing: Theme.spacingM

                            SettingsNavCard {
                                width: parent.width
                                iconName: "tune"
                                title: I18n.tr("General")
                                description: I18n.tr("Position, behavior, and core top bar settings")
                                onClicked: root.parentModal?.openTopBarSubPage("topbar_settings")
                            }

                            SettingsNavCard {
                                width: parent.width
                                iconName: "palette"
                                title: I18n.tr("Appearance")
                                description: I18n.tr("Style, colors, and visual behavior of the top bar")
                                onClicked: root.parentModal?.openTopBarSubPage("topbar_appearance")
                            }

                            SettingsNavCard {
                                width: parent.width
                                iconName: "widgets"
                                title: I18n.tr("Widgets")
                                description: I18n.tr("Choose and arrange widgets shown in the top bar")
                                onClicked: root.parentModal?.openTopBarSubPage("topbar_widgets")
                            }

                            SettingsNavCard {
                                width: parent.width
                                iconName: "view_module"
                                title: I18n.tr("Workspaces")
                                description: I18n.tr("Workspace indicators and switching behavior")
                                onClicked: root.parentModal?.openTopBarSubPage("workspaces")
                            }

                            SettingsNavCard {
                                width: parent.width
                                iconName: "frame_source"
                                title: I18n.tr("Frame")
                                description: I18n.tr("Configure frame layout and surface behavior")
                                onClicked: root.parentModal?.openTopBarSubPage("frame")
                            }

                            SettingsNavCard {
                                width: parent.width
                                iconName: "view_in_ar"
                                title: I18n.tr("Island")
                                description: I18n.tr("Configure the Dank Island and its instances")
                                onClicked: root.parentModal?.openTopBarSubPage("dank_island")
                            }

                            SettingsNavCard {
                                width: parent.width
                                iconName: "space_dashboard"
                                title: I18n.tr("Dashboard")
                                description: I18n.tr("Manage dashboard tabs and quick-access content")
                                onClicked: root.parentModal?.openTopBarSubPage("dashboard")
                            }
                        }
                    }
        }
    }
}
