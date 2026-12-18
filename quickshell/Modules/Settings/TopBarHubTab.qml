pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null
    readonly property int activeCount: SettingsData.barConfigs.filter(bar => bar.enabled).length
    readonly property string recoveryCommand: "qs ipc call settings openWith topbar"
    property string pendingDelete: ""

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    function summary(bar) {
        const edges = [I18n.tr("Top"), I18n.tr("Bottom"), I18n.tr("Left"), I18n.tr("Right")];
        const layout = SettingsData.isIslandBarConfig(bar) ? I18n.tr("Island") : SettingsData.isFrameBarConfig(bar) ? I18n.tr("Frame") : I18n.tr("Standard");
        const screens = bar.screenPreferences ?? ["all"];
        const displays = screens.includes("all") ? I18n.tr("All displays") : screens.length === 1 ? I18n.tr("1 display") : I18n.tr("%1 displays").arg(screens.length);
        const count = (bar.leftWidgets?.length ?? 0) + (SettingsData.isIslandBarConfig(bar) ? 0 : bar.centerWidgets?.length ?? 0) + (bar.rightWidgets?.length ?? 0);
        return [layout, edges[bar.position ?? 0], displays, count === 1 ? I18n.tr("1 widget") : I18n.tr("%1 widgets").arg(count)].join("  ·  ");
    }

    component PageGrid: GridLayout {
        width: parent.width
        columns: width >= 44 * Theme.fontSizeMedium ? 2 : 1
        columnSpacing: Theme.spacingM
        rowSpacing: Theme.spacingS
    }

    component PageLink: SettingsNavCard {
        required property string page
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        Layout.minimumWidth: 0
        onClicked: root.parentModal?.openTopBarSubPage(page)
    }

    Timer {
        id: resetDelete
        interval: 5000
        onTriggered: root.pendingDelete = ""
    }

    DankFlickable {
        anchors.fill: parent
        clip: true
        contentHeight: content.implicitHeight + Theme.spacingXL
        contentWidth: width
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Column {
            id: content
            width: parent.width
            spacing: Theme.spacingL

            RowLayout {
                width: parent.width
                spacing: Theme.spacingM

                Column {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS

                    StyledText {
                        text: I18n.tr("TopBar")
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        color: Theme.surfaceText
                    }

                    StyledText {
                        text: I18n.tr("%1 of %2 bars enabled").arg(root.activeCount).arg(SettingsData.barConfigs.length)
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                    }
                }

                SettingsButton {
                    Layout.alignment: Qt.AlignRight
                    text: I18n.tr("Add Bar")
                    iconName: "add"
                    visible: SettingsData.barConfigs.length < 4
                    onClicked: SettingsUiState.createBar()
                }
            }

            SettingsCard {
                title: I18n.tr("Configurations")
                iconName: "toolbar"
                settingKey: "barConfigurations"
                tags: ["configurations", "bars", "layout", "standard", "frame", "island"]

                RowLayout {
                    width: parent.width
                    visible: root.activeCount === 0

                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.tr("No bars are enabled") + "\n" + root.recoveryCommand
                        color: Theme.warning
                        wrapMode: Text.Wrap
                    }

                    DankActionButton {
                        iconName: "content_copy"
                        tooltipText: I18n.tr("Copy command to reopen TopBar settings")
                        onClicked: {
                            Quickshell.execDetached(["dms", "cl", "copy", root.recoveryCommand]);
                            ToastService.showInfo(I18n.tr("Copied to clipboard"));
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.spacingS

                    Repeater {
                        model: SettingsData.barConfigs

                        Rectangle {
                            id: row
                            required property var modelData
                            readonly property bool selected: SettingsUiState.selectedBarId === modelData.id
                            readonly property bool confirming: root.pendingDelete === modelData.id
                            width: parent.width
                            height: controls.implicitHeight + Theme.spacingM * 2
                            radius: SettingsData.settingsCardRadius
                            color: selected ? Theme.withAlpha(Theme.primary, 0.12) : Theme.chipSurface
                            border.width: selected || selection.activeFocus ? 2 : 1
                            border.color: selected || selection.activeFocus ? Theme.primary : Theme.outlineMedium

                            RowLayout {
                                id: controls
                                anchors.centerIn: parent
                                width: parent.width - Theme.spacingM * 2
                                spacing: Theme.spacingS

                                Item {
                                    id: selection
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    implicitHeight: details.implicitHeight
                                    activeFocusOnTab: true
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.name: row.modelData.name
                                    Accessible.checked: row.selected
                                    Accessible.onPressAction: select()
                                    Keys.onSpacePressed: select()
                                    Keys.onReturnPressed: select()

                                    function select() {
                                        root.pendingDelete = "";
                                        SettingsUiState.selectedBarId = row.modelData.id;
                                    }

                                    RowLayout {
                                        id: details
                                        width: parent.width
                                        spacing: Theme.spacingM

                                        DankIcon {
                                            name: row.selected ? "check_circle" : "radio_button_unchecked"
                                            color: row.selected ? Theme.primary : Theme.surfaceVariantText
                                            size: Theme.iconSize
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            spacing: Theme.spacingXS

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: row.modelData.name
                                                textFormat: Text.PlainText
                                                font.weight: Font.DemiBold
                                                color: Theme.surfaceText
                                                elide: Text.ElideRight
                                            }

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: row.confirming ? I18n.tr("Click delete again to remove this bar") : root.summary(row.modelData)
                                                color: row.confirming ? Theme.error : Theme.surfaceVariantText
                                                font.pixelSize: Theme.fontSizeSmall
                                                wrapMode: Text.Wrap
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: selection.select()
                                    }
                                }

                                DankToggle {
                                    Accessible.name: row.modelData.name
                                    checked: row.modelData.enabled
                                    onToggled: checked => SettingsData.setBarEnabled(row.modelData.id, checked)
                                }

                                DankActionButton {
                                    visible: row.modelData.id !== "default"
                                    iconName: row.confirming ? "delete_forever" : "delete"
                                    iconColor: row.confirming ? Theme.error : Theme.surfaceVariantText
                                    tooltipText: I18n.tr("Delete bar")
                                    buttonSize: 32
                                    onClicked: {
                                        const id = row.modelData.id;
                                        if (!row.confirming) {
                                            root.pendingDelete = id;
                                            resetDelete.restart();
                                            return;
                                        }
                                        root.pendingDelete = "";
                                        SettingsData.deleteBarConfig(id);
                                    }
                                }
                            }
                        }
                    }
                }

                StyledText {
                    width: parent.width
                    text: I18n.tr("Layout for %1").arg(SettingsUiState.selectedBar?.name ?? "")
                    textFormat: Text.PlainText
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                    elide: Text.ElideRight
                }

                SettingsLayoutPicker {}
            }

            SettingsCard {
                title: I18n.tr("Bar settings")
                iconName: "tune"
                settingKey: "barNavigation"

                PageGrid {
                    PageLink {
                        page: "topbar_settings"
                        iconName: "tune"
                        title: I18n.tr("General")
                        description: I18n.tr("Name, position, displays and visibility")
                    }
                    PageLink {
                        page: "topbar_appearance"
                        iconName: "palette"
                        title: I18n.tr("Appearance")
                        description: I18n.tr("Spacing, opacity, borders and shadows")
                    }
                    PageLink {
                        page: "topbar_widgets"
                        iconName: "widgets"
                        title: I18n.tr("Widgets")
                        description: I18n.tr("Choose and arrange widgets")
                    }
                    PageLink {
                        page: "workspaces"
                        iconName: "view_module"
                        title: I18n.tr("Workspaces")
                        description: I18n.tr("Indicators, app icons and navigation")
                    }
                }
            }

            SettingsCard {
                title: I18n.tr("Related surfaces")
                iconName: "layers"
                settingKey: "barSurfaces"

                PageGrid {
                    PageLink {
                        page: "frame"
                        iconName: "frame_source"
                        title: I18n.tr("Frame")
                        description: I18n.tr("Borders, display assignment and integrations")
                    }
                    PageLink {
                        page: "dank_island"
                        iconName: "view_in_ar"
                        title: I18n.tr("Island")
                        description: I18n.tr("Compact layout, notifications and motion")
                    }
                    PageLink {
                        page: "dashboard"
                        iconName: "space_dashboard"
                        title: I18n.tr("Dashboard")
                        description: I18n.tr("Tabs and quick access")
                    }
                }
            }
        }
    }
}
