import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null

    Column {
        id: headerColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingS
        visible: root.parentModal?.generalSubPage === "general_running_apps"
        height: visible ? implicitHeight : 0

        Row {
            width: parent.width
            spacing: Theme.spacingM
            visible: root.parentModal?.generalSubPage === "general_running_apps"

            DankActionButton {
                iconName: I18n.isRtl ? "chevron_right" : "chevron_left"
                iconSize: Theme.iconSize
                iconColor: Theme.surfaceText
                buttonSize: 36
                anchors.verticalCenter: parent.verticalCenter
                onClicked: root.parentModal?.goBackGeneralHub()
            }

            StyledText {
                text: I18n.tr("Running Apps")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Medium
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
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
            topPadding: 4
            width: parent.width
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXL

            SettingsCard {
                width: parent.width
                iconName: "find_replace"
                title: I18n.tr("App ID Substitutions")
                settingKey: "appIdSubstitutions"
                tags: ["app", "icon", "substitution", "replacement", "pattern", "window", "class", "regex"]

                headerActions: [
                    DankActionButton {
                        buttonSize: 36
                        iconName: "restart_alt"
                        iconSize: 20
                        visible: JSON.stringify(SettingsData.appIdSubstitutions) !== JSON.stringify(SettingsData.getDefaultAppIdSubstitutions())
                        iconColor: Theme.surfaceVariantText
                        onClicked: SettingsData.resetAppIdSubstitutions()
                    },
                    DankActionButton {
                        buttonSize: 36
                        iconName: "add"
                        iconSize: 20
                        iconColor: Theme.primary
                        onClicked: SettingsData.addAppIdSubstitution("", "", "exact")
                    }
                ]

                Column {
                    width: parent.width
                    spacing: Theme.spacingS

                    StyledText {
                        text: I18n.tr("Map window class names to icon names for proper icon display")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        wrapMode: Text.WordWrap
                        width: parent.width
                        bottomPadding: Theme.spacingS
                    }

                    Repeater {
                        model: SettingsData.appIdSubstitutions

                        delegate: Rectangle {
                            id: subItem
                            width: parent.width
                            height: subColumn.implicitHeight + Theme.spacingM
                            radius: Theme.cornerRadius
                            color: Theme.floatingWindowFieldColor

                            Column {
                                id: subColumn
                                anchors.fill: parent
                                anchors.margins: Theme.spacingS
                                spacing: Theme.spacingS

                                Row {
                                    width: parent.width
                                    spacing: Theme.spacingS

                                    Column {
                                        width: (parent.width - deleteBtn.width - Theme.spacingS) / 2
                                        spacing: Theme.spacingXXS

                                        StyledText {
                                            text: I18n.tr("Pattern")
                                            font.pixelSize: Theme.fontSizeSmall - 1
                                            color: Theme.surfaceVariantText
                                        }

                                        DankTextField {
                                            id: patternField
                                            width: parent.width
                                            text: modelData.pattern
                                            font.pixelSize: Theme.fontSizeSmall
                                            onEditingFinished: SettingsData.updateAppIdSubstitution(index, text, replacementField.text, modelData.type)
                                        }
                                    }

                                    Column {
                                        width: (parent.width - deleteBtn.width - Theme.spacingS) / 2
                                        spacing: Theme.spacingXXS

                                        StyledText {
                                            text: I18n.tr("Replacement")
                                            font.pixelSize: Theme.fontSizeSmall - 1
                                            color: Theme.surfaceVariantText
                                        }

                                        DankTextField {
                                            id: replacementField
                                            width: parent.width
                                            text: modelData.replacement
                                            font.pixelSize: Theme.fontSizeSmall
                                            onEditingFinished: SettingsData.updateAppIdSubstitution(index, patternField.text, text, modelData.type)
                                        }
                                    }

                                    Item {
                                        id: deleteBtn
                                        width: 32
                                        height: 40
                                        anchors.verticalCenter: parent.verticalCenter

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: Theme.cornerRadius
                                            color: deleteArea.containsMouse ? Theme.withAlpha(Theme.error, 0.2) : Theme.withAlpha(Theme.error, 0)
                                        }

                                        DankIcon {
                                            anchors.centerIn: parent
                                            name: "delete"
                                            size: 18
                                            color: deleteArea.containsMouse ? Theme.error : Theme.surfaceVariantText
                                        }

                                        MouseArea {
                                            id: deleteArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: SettingsData.removeAppIdSubstitution(index)
                                        }
                                    }
                                }

                                Column {
                                    width: 120
                                    spacing: Theme.spacingXXS

                                    StyledText {
                                        text: I18n.tr("Type")
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                        color: Theme.surfaceVariantText
                                    }

                                    DankDropdown {
                                        width: parent.width
                                        compactMode: true
                                        dropdownWidth: 120
                                        currentValue: modelData.type
                                        options: ["exact", "contains", "regex"]
                                        onValueChanged: value => SettingsData.updateAppIdSubstitution(index, modelData.pattern, modelData.replacement, value)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
