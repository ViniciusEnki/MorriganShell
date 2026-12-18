import QtQuick
import qs.Common
import qs.Services
import qs.Widgets

Item {
    id: root

    property int widgetIndex: -1
    readonly property var widgetData: {
        if (widgetIndex < 0)
            return null;
        const widgets = SettingsData.controlCenterWidgets || [];
        return widgets[widgetIndex] || null;
    }

    visible: widgetIndex >= 0
    z: 10000

    component SettingLabel: Row {
        id: caption
        required property string field
        required property string label
        property string hint: ""
        width: parent.width
        Column {
            width: parent.width - restore.width
            anchors.verticalCenter: parent.verticalCenter
            StyledText { width: parent.width; text: caption.label }
            StyledText {
                width: parent.width
                visible: !!caption.hint
                text: caption.hint
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }
        }
        ResetButton {
            id: restore
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.widgetData?.[caption.field] !== undefined
            onClicked: {
                if (caption.field === "customName")
                    nameField.text = "";
                root.persist(caption.field, undefined);
            }
        }
    }

    function open(index) {
        widgetIndex = index;
        nameField.text = widgetData?.customName ?? "";
        scroll.contentY = 0;
    }

    function close() {
        if (networkOptions.visible)
            saveName();
        widgetIndex = -1;
    }

    function saveName() {
        if (networkOptions.visible && nameField.text.trim() !== (widgetData?.customName ?? ""))
            persist("customName", nameField.text.trim());
    }

    function persist(key, value) {
        const widgets = (SettingsData.controlCenterWidgets || []).slice();
        if (root.widgetIndex < 0 || root.widgetIndex >= widgets.length)
            return;
        const updated = Object.assign({}, widgets[root.widgetIndex]);
        if (value === undefined)
            delete updated[key];
        else
            updated[key] = value;
        widgets[root.widgetIndex] = updated;
        SettingsData.set("controlCenterWidgets", widgets);
    }

    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
            onWheel: event => event.accepted = true
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(420, root.width - 2 * Theme.spacingM)
        height: Math.min(root.height - 2 * Theme.spacingM, options.implicitHeight + header.height + 3 * Theme.spacingM)
        radius: Theme.cornerRadius
        color: Theme.surfaceContainer
        border.color: Theme.outlineStrong
        MouseArea { anchors.fill: parent }

        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacingM
            height: 34

            StyledText {
                anchors.left: parent.left
                anchors.right: closeButton.left
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Widget settings")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            DankActionButton {
                id: closeButton
                anchors.right: parent.right
                iconName: "close"
                buttonSize: header.height
                tooltipText: I18n.tr("Close")
                onClicked: root.close()
            }
        }

        DankFlickable {
            scrollbarEnabled: SettingsData.centerProfiles.options.showEditorScrollbar
            id: scroll
            anchors.top: header.bottom
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacingM
            contentHeight: options.implicitHeight
            contentWidth: width
            interactive: contentHeight > height
            clip: true

            Column {
                id: options
                width: parent.width
                spacing: Theme.spacingS
                Column {
                    id: networkOptions
                    visible: ["wifi", "bluetooth"].includes(root.widgetData?.id)
                    width: parent.width
                    spacing: Theme.spacingS
                    SettingLabel { field: "customName"; label: I18n.tr("Display name"); hint: I18n.tr("Leave blank to follow the device.") }
                    DankTextField {
                        id: nameField
                        width: parent.width
                        placeholderText: I18n.tr("Automatic")
                        maximumLength: 128
                        showClearButton: true
                        onEditingFinished: root.saveName()
                        onAccepted: root.saveName()
                    }
                    StyledText { text: I18n.tr("Icon") }
                    Row {
                        width: parent.width
                        spacing: Theme.spacingS
                        DankIconPicker {
                            width: parent.width - resetIcon.width - parent.spacing
                            currentIcon: root.widgetData?.customIcon || ""
                            onIconSelected: name => root.persist("customIcon", name)
                        }
                        DankActionButton {
                            id: resetIcon
                            iconName: "restart_alt"
                            tooltipText: I18n.tr("Automatic")
                            onClicked: root.persist("customIcon", "")
                        }
                    }
                }
                SettingLabel {
                    field: "preferredPlayer"
                    visible: priority.visible
                    label: I18n.tr("Preferred player")
                    hint: I18n.tr("Prioritize this player while it is playing.")
                }
                DankDropdown {
                    id: priority
                    width: parent.width
                    visible: root.widgetData?.id === "mediaPlayer"
                    readonly property string automatic: I18n.tr("Automatic")
                    Binding on currentValue { value: root.widgetData?.preferredPlayer || priority.automatic }
                    options: visible ? Array.from(new Set([automatic, currentValue].concat(MprisController.availablePlayers.map(p => p.identity).filter(Boolean)))) : []
                    onValueChanged: value => root.persist("preferredPlayer", value === automatic ? "" : value)
                }
                Column {
                    width: parent.width
                    visible: root.widgetData?.id === "mediaPlayer" && root.widgetData?.showBackground !== false
                    SettingLabel {
                        field: "backgroundBlur"
                        label: I18n.tr("Background blur") + "  " + blurSlider.value + "%"
                        hint: I18n.tr("Only affects the artwork behind the track.")
                    }
                    DankSlider {
                        id: blurSlider
                        width: parent.width
                        minimum: 0
                        maximum: 100
                        step: 1
                        showValue: false
                        wheelEnabled: false
                        readonly property int saved: Math.max(minimum, Math.min(maximum, root.widgetData?.backgroundBlur ?? 65))
                        onSavedChanged: value = saved
                        Component.onCompleted: value = saved
                        onSliderDragFinished: value => root.persist("backgroundBlur", value)
                    }
                }
                Column {
                    width: parent.width
                    visible: root.widgetData?.id === "mediaPlayer" && root.widgetData?.showArt !== false
                    SettingLabel {
                        field: "artScale"
                        label: I18n.tr("Album art size") + "  " + artSize.value + "%"
                        hint: I18n.tr("Percentage of available space.")
                    }
                    DankSlider {
                        id: artSize
                        width: parent.width
                        minimum: 50
                        maximum: 100
                        step: 5
                        showValue: false
                        wheelEnabled: false
                        readonly property int saved: Math.max(minimum, Math.min(maximum, root.widgetData?.artScale ?? 100))
                        onSavedChanged: value = saved
                        Component.onCompleted: value = saved
                        onSliderDragFinished: value => root.persist("artScale", value)
                    }
                }
                Repeater {
                    model: root.widgetData?.id === "quickTiles" ? [
                        { key: "showBackground", label: I18n.tr("Show background") }
                    ] : root.widgetData?.id === "diskUsage" ? [
                        { key: "showMountPath", label: I18n.tr("Show mount path") }
                    ] : root.widgetData?.id === "userProfile" ? [
                        { key: "showAvatar", label: I18n.tr("Profile photo") },
                        { key: "showName", label: I18n.tr("User name") },
                        { key: "showUptime", label: I18n.tr("Uptime") },
                        { key: "showLock", label: I18n.tr("Lock screen") },
                        { key: "showPower", label: I18n.tr("Power menu") },
                        { key: "showSettings", label: I18n.tr("Settings") }
                    ] : root.widgetData?.id === "mediaPlayer" ? [
                        { key: "hideWhenIdle", label: I18n.tr("Hide when no media is available") },
                        { key: "showArt", label: I18n.tr("Album art") },
                        { key: "showBackground", label: I18n.tr("Artwork background") },
                        { key: "showArtist", label: I18n.tr("Artist") },
                        { key: "showPlayer", label: I18n.tr("Player name") },
                        { key: "showControls", label: I18n.tr("Audio controls") },
                        { key: "showTimes", label: I18n.tr("Playback times") },
                        { key: "showProgress", label: I18n.tr("Progress bar") },
                        { key: "showVisualizer", label: I18n.tr("Audio visualizer") }
                    ] : root.widgetData?.id === "notificationCenter" ? [
                        { key: "scrollEnabled", label: I18n.tr("Show scrollbar") },
                        { key: "showIcon", label: I18n.tr("Do Not Disturb button") },
                        { key: "showLabel", label: I18n.tr("Label") },
                        { key: "showCount", label: I18n.tr("Tab counts") },
                        { key: "showBadge", label: I18n.tr("Unread indicator") },
                        { key: "showDnd", label: I18n.tr("Duration button") },
                        { key: "showHistory", label: I18n.tr("History tab") },
                        { key: "showSettings", label: I18n.tr("Settings button") },
                        { key: "showClear", label: I18n.tr("Clear button") },
                        { key: "hideWhenEmpty", label: I18n.tr("Hide when empty") }
                    ] : []
                    delegate: Row {
                        id: entry
                        required property var modelData
                        width: options.width
                        DankToggle {
                            width: parent.width - resetToggle.width
                            text: entry.modelData.label
                            checked: root.widgetData?.[entry.modelData.key] ?? (entry.modelData.key !== "hideWhenEmpty")
                            onToggled: value => root.persist(entry.modelData.key, value)
                        }
                        ResetButton {
                            id: resetToggle
                            anchors.verticalCenter: parent.verticalCenter
                            enabled: root.widgetData?.[entry.modelData.key] !== undefined
                            onClicked: root.persist(entry.modelData.key, undefined)
                        }
                    }
                }
                Column {
                    visible: root.widgetData?.id === "mediaPlayer" && root.widgetData?.showVisualizer !== false
                    width: parent.width
                    SettingLabel {
                        field: "visualizerScale"
                        label: I18n.tr("Visualizer scale") + "  " + scaleSlider.value + "%"
                        hint: I18n.tr("Height of the audio wave.")
                    }
                    DankSlider {
                        id: scaleSlider
                        width: parent.width
                        minimum: 25
                        maximum: 300
                        step: 5
                        showValue: false
                        readonly property int saved: Math.max(minimum, Math.min(maximum, root.widgetData?.visualizerScale ?? 100))
                        onSavedChanged: value = saved
                        Component.onCompleted: value = saved
                        wheelEnabled: false
                        onSliderDragFinished: value => root.persist("visualizerScale", value)
                    }
                }
                SettingLabel {
                    visible: devicePicker.visible
                    field: "deviceName"
                    label: I18n.tr("Brightness device")
                    hint: I18n.tr("Choose the screen controlled by this slider.")
                }
                DankDropdown {
                    id: devicePicker
                    readonly property string automatic: I18n.tr("Automatic")
                    width: parent.width
                    visible: root.widgetData?.id === "brightnessSlider"
                    options: visible ? [automatic].concat((DisplayService.devices ?? []).map(d => d.name)) : []
                    Binding on currentValue { value: root.widgetData?.deviceName || devicePicker.automatic }
                    onValueChanged: value => root.persist("deviceName", value === automatic ? "" : value)
                }
            }
        }
    }
}
