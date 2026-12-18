import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null

    TopBarPageHeader {
        id: headerColumn
        showBack: root.parentModal?.topBarSubPage === "workspaces"
        title: I18n.tr("Workspaces")
        selectBar: true
        onBack: root.parentModal?.goBackTopBarHub()
    }

    DankFlickable {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerColumn.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: headerColumn.visible ? Theme.spacingM : 0
        clip: true
        contentHeight: mainColumn.height + Theme.spacingXL
        contentWidth: width
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Column {
            id: mainColumn

            topPadding: Theme.spacingXS
            bottomPadding: Theme.spacingXL
            width: parent.width
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXL

            SettingsCard {
                width: parent.width
                iconName: "view_module"
                title: I18n.tr("Workspace indicators")
                settingKey: "workspaceSettings"

                SettingsToggleRow {
                    settingKey: "showWorkspaceIndex"
                    tags: ["workspace", "index", "numbers", "labels"]
                    text: I18n.tr("Workspace Index Numbers")
                    description: I18n.tr("Show workspace index numbers in the top bar workspace switcher")
                    checked: SettingsUiState.workspaces.showWorkspaceIndex
                    onToggled: checked => SettingsUiState.setWorkspace("showWorkspaceIndex", checked)
                }

                SettingsToggleRow {
                    settingKey: "showWorkspaceName"
                    tags: ["workspace", "name", "labels"]
                    text: I18n.tr("Workspace Names")
                    description: I18n.tr("Show workspace name on horizontal bars, and first letter on vertical bars")
                    checked: SettingsUiState.workspaces.showWorkspaceName
                    onToggled: checked => SettingsUiState.setWorkspace("showWorkspaceName", checked)
                }

                SettingsDropdownRow {
                    settingKey: "workspaceSwitcherStyle"
                    tags: ["workspace", "style", "pills", "dots"]
                    text: I18n.tr("Workspace Switcher Style")
                    description: I18n.tr("Choose between pill or dot style for workspace indicators")
                    options: [I18n.tr("Pills"), I18n.tr("Dots")]
                    currentValue: SettingsUiState.workspaces.workspaceSwitcherStyle === "pills" ? I18n.tr("Pills") : I18n.tr("Dots")
                    onValueChanged: value => SettingsUiState.setWorkspace("workspaceSwitcherStyle", value === I18n.tr("Pills") ? "pills" : "dots")
                }

                SettingsToggleRow {
                    settingKey: "workspaceUniformSize"
                    tags: ["workspace", "size", "uniform", "equal"]
                    text: I18n.tr("Uniform Workspace Size")
                    description: I18n.tr("Make all workspace indicators the same size, regardless of active state")
                    checked: SettingsUiState.workspaces.workspaceUniformSize
                    onToggled: checked => SettingsUiState.setWorkspace("workspaceUniformSize", checked)
                }

                SettingsToggleRow {
                    settingKey: "showWorkspacePadding"
                    tags: ["workspace", "padding", "minimum"]
                    text: I18n.tr("Workspace Padding")
                    description: I18n.tr("Always show a minimum number of workspaces, even if fewer are available")
                    checked: SettingsUiState.workspaces.showWorkspacePadding
                    onToggled: checked => SettingsUiState.setWorkspace("showWorkspacePadding", checked)
                }

                SettingsSliderRow {
                    settingKey: "workspacePaddingCount"
                    text: I18n.tr("Minimum workspaces")
                    visible: SettingsUiState.workspaces.showWorkspacePadding
                    value: SettingsUiState.workspaces.workspacePaddingCount
                    minimum: 2
                    maximum: 10
                    step: 1
                    showInlineValue: true
                    defaultValue: 3
                    onSliderValueChanged: value => SettingsUiState.setWorkspace("workspacePaddingCount", value)
                }

                SettingsToggleRow {
                    settingKey: "workspacePreservePositions"
                    tags: ["workspace", "positions", "preserve", "order"]
                    text: I18n.tr("Preserve Workspace Positions")
                    description: I18n.tr("Keep workspaces at their numbered positions, inserting placeholders for gaps")
                    visible: SettingsUiState.workspaces.showWorkspacePadding
                    checked: SettingsUiState.workspaces.workspacePreservePositions
                    onToggled: checked => SettingsUiState.setWorkspace("workspacePreservePositions", checked)
                }

            }

            SettingsCard {
                iconName: "apps"
                title: I18n.tr("Application icons")
                visible: CompositorService.isNiri || CompositorService.isHyprland || CompositorService.isMango || CompositorService.isAqueous

                SettingsToggleRow {
                    settingKey: "showWorkspaceApps"
                    tags: ["workspace", "apps", "icons", "applications"]
                    text: I18n.tr("Show Workspace Apps")
                    description: I18n.tr("Display application icons in workspace indicators")
                    checked: SettingsUiState.workspaces.showWorkspaceApps
                    enabled: !CompositorService.isAqueous || (AqueousService.available && Quickshell.env("DMS_FORCE_EXTWS") !== "1")
                    onToggled: checked => SettingsUiState.setWorkspace("showWorkspaceApps", checked)
                }

                SettingsSliderRow {
                    settingKey: "maxWorkspaceIcons"
                    text: I18n.tr("Max apps to show")
                    visible: SettingsUiState.workspaces.showWorkspaceApps
                    value: SettingsUiState.workspaces.maxWorkspaceIcons
                    minimum: 0
                    maximum: 99
                    step: 1
                    showInlineValue: true
                    defaultValue: 3
                    onSliderValueChanged: value => SettingsUiState.setWorkspace("maxWorkspaceIcons", value)
                }

                SettingsSliderRow {
                    visible: SettingsUiState.workspaces.showWorkspaceApps
                    text: I18n.tr("Icon Size")
                    value: SettingsUiState.workspaces.workspaceAppIconSizeOffset
                    minimum: 0
                    maximum: 10
                    unit: "px"
                    defaultValue: 0
                    onSliderValueChanged: newValue => SettingsUiState.setWorkspace("workspaceAppIconSizeOffset", newValue)
                }

                SettingsToggleRow {
                    settingKey: "groupWorkspaceApps"
                    tags: ["workspace", "apps", "icons", "group", "grouped", "collapse"]
                    text: I18n.tr("Group Workspace Apps")
                    description: I18n.tr("Group repeated application icons in unfocused workspaces")
                    checked: SettingsUiState.workspaces.groupWorkspaceApps
                    visible: SettingsUiState.workspaces.showWorkspaceApps
                    onToggled: checked => SettingsUiState.setWorkspace("groupWorkspaceApps", checked)
                }

                SettingsToggleRow {
                    settingKey: "groupActiveWorkspaceApps"
                    tags: ["workspace", "apps", "icons", "group", "grouped", "active", "focused"]
                    text: I18n.tr("Group Active Workspace")
                    description: I18n.tr("Also group repeated application icons on the active workspace")
                    checked: SettingsUiState.workspaces.groupActiveWorkspaceApps
                    visible: SettingsUiState.workspaces.showWorkspaceApps && SettingsUiState.workspaces.groupWorkspaceApps
                    onToggled: checked => SettingsUiState.setWorkspace("groupActiveWorkspaceApps", checked)
                }

                SettingsToggleRow {
                    settingKey: "workspaceActiveAppHighlightEnabled"
                    tags: ["workspace", "apps", "icons", "highlight", "active", "focused"]
                    text: I18n.tr("Highlight Active Workspace App")
                    description: I18n.tr("Highlight the currently focused app inside workspace indicators")
                    checked: SettingsUiState.workspaces.workspaceActiveAppHighlightEnabled
                    visible: SettingsUiState.workspaces.showWorkspaceApps
                    onToggled: checked => SettingsUiState.setWorkspace("workspaceActiveAppHighlightEnabled", checked)
                }

            }

            SettingsCard {
                iconName: "swap_horiz"
                title: I18n.tr("Navigation and displays")
                visible: CompositorService.isNiri || CompositorService.isHyprland || CompositorService.isMango || CompositorService.isSway || CompositorService.isScroll || CompositorService.isMiracle || CompositorService.isAqueous

                SettingsToggleRow {
                    settingKey: "workspaceFollowFocus"
                    tags: ["workspace", "focus", "follow", "monitor"]
                    text: I18n.tr("Follow Monitor Focus")
                    description: I18n.tr("Show workspaces of the currently focused monitor")
                    checked: SettingsUiState.workspaces.workspaceFollowFocus
                    onToggled: checked => SettingsUiState.setWorkspace("workspaceFollowFocus", checked)
                }

                SettingsToggleRow {
                    settingKey: "showOccupiedWorkspacesOnly"
                    tags: ["workspace", "occupied", "active", "windows"]
                    text: I18n.tr("Show Occupied Workspaces Only")
                    description: I18n.tr("Show the active workspace and workspaces with windows")
                    checked: SettingsUiState.workspaces.showOccupiedWorkspacesOnly
                    visible: CompositorService.isNiri || CompositorService.isHyprland || CompositorService.isMango || CompositorService.isAqueous
                    enabled: !CompositorService.isAqueous || (AqueousService.available && Quickshell.env("DMS_FORCE_EXTWS") !== "1")
                    onToggled: checked => SettingsUiState.setWorkspace("showOccupiedWorkspacesOnly", checked)
                }

                SettingsToggleRow {
                    settingKey: "reverseScrolling"
                    tags: ["workspace", "scroll", "scrolling", "reverse", "direction"]
                    text: I18n.tr("Reverse Scrolling Direction")
                    description: I18n.tr("Reverse workspace switch direction when scrolling over the bar")
                    checked: SettingsUiState.workspaces.reverseScrolling
                    visible: CompositorService.isNiri || CompositorService.isHyprland || CompositorService.isMango || CompositorService.isAqueous
                    onToggled: checked => SettingsUiState.setWorkspace("reverseScrolling", checked)
                }

                SettingsToggleRow {
                    settingKey: "workspaceDragReorder"
                    tags: ["workspace", "drag", "reorder", "sort", "move"]
                    text: I18n.tr("Drag to Reorder")
                    description: I18n.tr("Drag workspace indicators to reorder them")
                    checked: SettingsUiState.workspaces.workspaceDragReorder
                    visible: CompositorService.isNiri
                    onToggled: checked => SettingsUiState.setWorkspace("workspaceDragReorder", checked)
                }

                SettingsToggleRow {
                    settingKey: "dwlShowAllTags"
                    tags: ["dwl", "tags", "workspace"]
                    text: I18n.tr("Show All Tags")
                    description: I18n.tr("Show all 9 tags instead of only occupied tags")
                    checked: SettingsUiState.workspaces.dwlShowAllTags
                    visible: CompositorService.isMango && !SettingsUiState.workspaces.showOccupiedWorkspacesOnly
                    onToggled: checked => SettingsUiState.setWorkspace("dwlShowAllTags", checked)
                }
            }

            WorkspaceAppearanceCard {
                width: parent.width
            }

            SettingsCard {
                width: parent.width
                iconName: "label"
                title: I18n.tr("Named Workspace Icons")
                settingKey: "workspaceIcons"
                visible: NiriService.hasNamedWorkspaces()

                StyledText {
                    width: parent.width
                    text: I18n.tr("Configure icons for named workspaces. Icons take priority over numbers when both are enabled.")
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.outline
                    wrapMode: Text.WordWrap
                }

                Repeater {
                    model: NiriService.getNamedWorkspaces()

                    Rectangle {
                        width: parent.width
                        height: workspaceIconRow.implicitHeight + Theme.spacingM
                        radius: Theme.cornerRadius
                        color: Theme.floatingWindowFieldColor
                        border.width: 0

                        Row {
                            id: workspaceIconRow

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theme.spacingM
                            anchors.rightMargin: Theme.spacingM
                            spacing: Theme.spacingM

                            StyledText {
                                text: "\"" + modelData + "\""
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                anchors.verticalCenter: parent.verticalCenter
                                width: 150
                                elide: Text.ElideRight
                            }

                            DankIconPicker {
                                id: iconPicker
                                anchors.verticalCenter: parent.verticalCenter

                                readonly property var iconData: SettingsUiState.workspaces.workspaceNameIcons[modelData]
                                function syncIcon() {
                                    setIcon(iconData?.value ?? "", iconData?.type ?? "icon");
                                }
                                Component.onCompleted: syncIcon()
                                onIconDataChanged: syncIcon()
                                onIconSelected: (name, type) => SettingsUiState.setWorkspaceIcon(modelData, { type, value: name })
                            }

                            Rectangle {
                                width: 28
                                height: 28
                                radius: Theme.cornerRadius
                                color: clearMouseArea.containsMouse ? Theme.errorHover : Theme.floatingWindowFieldColor
                                border.width: 0
                                anchors.verticalCenter: parent.verticalCenter

                                DankIcon {
                                    name: "close"
                                    size: 16
                                    color: clearMouseArea.containsMouse ? Theme.error : Theme.outline
                                    anchors.centerIn: parent
                                }

                                MouseArea {
                                    id: clearMouseArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: SettingsUiState.setWorkspaceIcon(modelData, null)
                                }
                            }

                            Item {
                                width: parent.width - 150 - 240 - 28 - Theme.spacingM * 4
                                height: 1
                            }
                        }
                    }
                }
            }
        }
    }
}
