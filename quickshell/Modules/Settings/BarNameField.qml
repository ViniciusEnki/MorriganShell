pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Services
import qs.Common
import qs.Widgets
import qs.Modules.Settings.Widgets

Column {
    id: root

    required property var config
    readonly property string savedName: config?.name ?? ""
    readonly property bool valid: SettingsData.validBarName(config?.id, field.text)
    spacing: Theme.spacingS

    function commit() {
        if (!config || !valid)
            return;
        const name = field.text.trim();
        if (name !== savedName)
            SettingsData.updateBarConfig(config.id, { name });
        field.text = name;
    }

    onSavedNameChanged: field.text = savedName

    RowLayout {
        width: parent.width
        spacing: Theme.spacingM

        StyledText {
            text: I18n.tr("Bar name")
            color: Theme.surfaceText
        }

        DankTextField {
            id: field
            Layout.fillWidth: true
            text: root.savedName
            onAccepted: root.commit()
        }

        SettingsButton {
            iconName: "check"
            toolTip: I18n.tr("Save")
            enabled: root.valid && field.text !== root.savedName
            onClicked: root.commit()
        }
    }

    RowLayout {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            id: command
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            font.family: root.valid ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: root.valid ? Theme.surfaceVariantText : Theme.error
            text: root.valid ? "qs ipc call bar toggle '" + root.savedName.replace(/'/g, "'\\''") + "'" : I18n.tr("Choose a unique, non-empty bar name.")
        }

        DankActionButton {
            iconName: "content_copy"
            tooltipText: I18n.tr("Copy command")
            buttonSize: 30
            visible: root.valid
            onClicked: {
                Quickshell.execDetached(["dms", "cl", "copy", command.text]);
                ToastService.showInfo(I18n.tr("Copied to clipboard"));
            }
        }
    }
}
