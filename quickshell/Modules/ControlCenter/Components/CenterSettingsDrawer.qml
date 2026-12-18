pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../../Common/settings/ControlCenterProfiles.js" as Profiles
import "../utils/layout.js" as Layout

Item {
    id: root

    required property var catalog
    required property int defaultMinHeight
    required property real availableWidth
    required property real availableHeight
    readonly property var limits: Layout.panelLimits(availableWidth, availableHeight, prefs, defaultMinHeight)
    readonly property var hints: ({
        minColumns: I18n.tr("Narrowest panel when resizing."),
        maxColumns: I18n.tr("Widest panel on this screen."),
        minHeight: I18n.tr("Space kept even with few widgets."),
        maxHeight: I18n.tr("Scroll beyond this height."),
        drawerWidth: I18n.tr("Width of this settings area."),
        drawerSide: I18n.tr("Automatic uses the free side."),
        resizeHandles: I18n.tr("Drag either edge to resize."),
        rowHeight: I18n.tr("Height of one grid row."),
        compactWidth: I18n.tr("Narrow tiles show only an icon."),
        animateGrid: I18n.tr("Smooth transitions when rearranging."),
        compactSliders: I18n.tr("Shrink rows with sliders only."),
        sliderHeight: I18n.tr("Height of compact rows."),
        sync: I18n.tr("Turn off to customize this profile."),
        accent: I18n.tr("Color of active controls."),
        background: I18n.tr("Fill behind the widgets."),
        showBackground: I18n.tr("Off removes fill, shadow and blur."),
        blur: I18n.tr("Allow system blur behind the panel."),
        shadow: I18n.tr("Allow the system shadow around the popup."),
        showBorder: I18n.tr("Outline around the entire panel."),
        borderWidth: I18n.tr("Thickness of the outer line."),
        borderOpacity: I18n.tr("Visibility of the outer line."),
        opacity: I18n.tr("Zero also removes blur and shadow."),
        widgetOpacity: I18n.tr("Includes widget text and icons."),
        drawerOpacity: I18n.tr("Fill behind these settings."),
        gap: I18n.tr("Distance between widgets."),
        padding: I18n.tr("Space around the grid."),
        radius: I18n.tr("Rounding of widget cards."),
        outerRadius: I18n.tr("Rounding of the panel itself."),
        innerRadius: I18n.tr("Icon tiles and album artwork."),
        innerPadding: I18n.tr("Side margins inside wide controls."),
        innerGap: I18n.tr("Space between icons and labels."),
        showScrollbar: I18n.tr("Hide the indicator and keep scrolling."),
        showEditorScrollbar: I18n.tr("Settings and widget library."),
        showDetailScrollbar: I18n.tr("Expanded controls and groups."),
        wheelStep: I18n.tr("Distance per mouse wheel notch."),
        scrollLabels: I18n.tr("Move labels that do not fit."),
        scrollMedia: I18n.tr("Track, artist and player name."),
        textSpeed: I18n.tr("How fast long text moves."),
        textGap: I18n.tr("Space before the next copy."),
        textDelay: I18n.tr("Wait before scrolling starts.")
    })
    signal closeRequested()
    property int page: 0
    readonly property var pages: [
        { icon: "person", title: I18n.tr("Profiles") },
        { icon: "aspect_ratio", title: I18n.tr("Panel size") },
        { icon: "grid_view", title: I18n.tr("Widget layout") },
        { icon: "palette", title: I18n.tr("Appearance") },
        { icon: "swap_vert", title: I18n.tr("Scrolling") },
        { icon: "text_fields", title: I18n.tr("Scrolling text") }
    ]
    readonly property var prefs: store.options
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true
    readonly property var store: SettingsData.centerProfiles
    readonly property var style: store.appearance
    property string operation: ""
    readonly property string newName: profileName.text.trim()
    readonly property bool unique: newName.length > 0 && !store.names.includes(newName)

    clip: true
    onPageChanged: {
        operation = "";
        scroll.contentY = 0;
    }

    function setWidgetEnabled(index, value) {
        const widgets = SettingsData.controlCenterWidgets.slice();
        if (!widgets[index])
            return;
        widgets[index] = Object.assign({}, widgets[index], {enabled: value});
        SettingsData.set("controlCenterWidgets", widgets);
    }

    function begin(action) {
        operation = action;
        profileName.text = action === "rename" ? store.current.name : "";
        if (action !== "delete")
            Qt.callLater(() => profileName.forceActiveFocus());
    }

    function apply() {
        if (operation === "reset")
            store.resetPreferences();
        else if (operation === "delete")
            store.removeCurrent();
        else if (!unique)
            return;
        else if (operation === "rename")
            store.rename(newName);
        else
            store.create(newName, operation === "copy");
        operation = "";
    }

    component FieldTitle: Column {
        id: caption
        required property string field
        required property string label
        width: parent.width
        Row {
            width: parent.width
            StyledText {
                width: parent.width - reset.width
                anchors.verticalCenter: parent.verticalCenter
                text: caption.label
                font.weight: Font.Medium
            }
            ResetButton {
                id: reset
                enabled: caption.field === "sync" ? !root.style.sync
                    : caption.field in (root.store.current.options ?? {}) || caption.field in root.style
                onClicked: root.store.resetField(caption.field)
            }
        }
        StyledText {
            width: parent.width
            text: root.hints[caption.field] ?? ""
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    component Switch: Row {
        id: option
        required property string field
        required property string text
        property bool fallback: true
        readonly property bool localStyle: !(field in Profiles.defaults)
        width: parent.width
        spacing: Theme.spacingS
        FieldTitle {
            width: parent.width - toggle.width - parent.spacing
            field: option.field
            label: option.text
        }
        DankToggle {
            id: toggle
            anchors.verticalCenter: parent.verticalCenter
            hideText: true
            checked: option.localStyle ? root.style[option.field] ?? option.fallback : root.prefs[option.field]
            onToggled: value => {
                if (option.localStyle)
                    root.store.customize(option.field, value);
                else
                    root.store.setOption(option.field, value);
            }
        }
    }

    component Heading: StyledText {
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.DemiBold
        color: Theme.surfaceText
    }

    component Measure: Column {
        id: measure
        required property string field
        required property string label
        readonly property var range: Profiles.optionRanges[field]
        property int low: range[0]
        property int high: range[1]
        property int effective: root.limits[field] !== undefined && field !== "drawerWidth" ? root.limits[field] : Math.min(high, root.prefs[field] ?? root.defaultMinHeight)
        property string unit: " px"
        property bool columns: false
        property int increment: 1
        width: parent.width

        function save(value) {
            if (range)
                root.store.setOption(field, value);
            else
                root.store.customize(field, value);
        }

        FieldTitle {
            field: measure.field
            label: measure.label + "   " + (measure.columns
                ? I18n.tr("%1 columns").arg(slider.value / 10) + " · " + Math.round(Layout.panelWidth(slider.value / 10)) + " px"
                : slider.value + measure.unit)
        }
        Row {
            width: parent.width
            DankActionButton {
                id: minus
                anchors.verticalCenter: parent.verticalCenter
                iconName: "remove"
                enabled: slider.value > measure.low
                onClicked: measure.save(Math.max(measure.low, slider.value - measure.increment))
            }
            DankSlider {
                id: slider
                width: parent.width - minus.width - plus.width
                minimum: measure.low
                maximum: Math.max(measure.low + 1, measure.high)
                enabled: measure.high > measure.low
                step: measure.increment
                showValue: false
                wheelEnabled: false
                onSliderDragFinished: value => measure.save(value)
                Component.onCompleted: value = measure.effective
            }
            DankActionButton {
                id: plus
                anchors.verticalCenter: parent.verticalCenter
                iconName: "add"
                enabled: slider.value < measure.high
                onClicked: measure.save(Math.min(measure.high, slider.value + measure.increment))
            }
        }
        onEffectiveChanged: slider.value = effective
    }

    component Palette: Row {
        id: swatches
        required property string field
        required property var choices
        required property string selected
        spacing: Theme.spacingS
        Repeater {
            model: swatches.choices
            delegate: Rectangle {
                id: swatch
                required property string modelData
                width: 36
                height: width
                radius: width / 2
                color: modelData === "auto" ? Theme.surfaceContainerLow : Theme[modelData]
                border.width: swatches.selected === modelData ? 2 : 1
                border.color: swatches.selected === modelData ? Theme.surfaceText : Theme.outlineStrong
                DankIcon {
                    anchors.centerIn: parent
                    visible: swatch.modelData === "auto" || swatches.selected === swatch.modelData
                    name: swatch.modelData === "auto" ? "format_color_reset" : "check"
                    size: 18
                    color: Theme.isLightColor(swatch.color) ? "#151515" : "#ffffff"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.store.customize(swatches.field, swatch.modelData)
                }
            }
        }
    }

    Rectangle {
        id: sheet
        anchors.fill: parent
        anchors.margins: Theme.spacingS
        radius: Theme.cornerRadius
        color: Theme.withAlpha(Theme.surfaceContainer, (Theme.ccStyle?.drawerOpacity ?? 100) / 100)
        border.color: Theme.outlineStrong
        MouseArea { anchors.fill: parent }

        Heading {
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacingL
            anchors.verticalCenter: closeButton.verticalCenter
            anchors.right: closeButton.left
            text: I18n.tr("Control Center")
            font.pixelSize: Theme.fontSizeLarge
            elide: Text.ElideRight
        }
        DankActionButton {
            id: closeButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theme.spacingM
            iconName: "close"
            tooltipText: I18n.tr("Close")
            onClicked: root.closeRequested()
        }

        Row {
            id: navigation
            anchors.top: closeButton.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXS
            Repeater {
                model: root.pages
                delegate: DankActionButton {
                    required property var modelData
                    required property int index
                    iconName: modelData.icon
                    tooltipText: modelData.title
                    iconColor: root.page === index ? Theme.primaryText : Theme.surfaceText
                    backgroundColor: root.page === index ? Theme.primary : "transparent"
                    onClicked: root.page = index
                }
            }
        }

        DankFlickable {
            id: scroll
            scrollbarEnabled: root.prefs.showEditorScrollbar
            anchors.top: navigation.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.spacingL
            anchors.topMargin: Theme.spacingS
            clip: true
            contentWidth: width
            contentHeight: pageContent.implicitHeight
            interactive: height < contentHeight

            Column {
                id: pageContent
                width: parent.width
                spacing: Theme.spacingS

                Heading { text: root.pages[root.page].title }
                Column {
                    width: parent.width
                    spacing: Theme.spacingS
                    visible: root.page === 0
                    DankDropdown {
                        id: profiles
                        width: parent.width
                        options: root.store.names
                        enabled: !root.operation
                        onValueChanged: value => root.store.select(root.store.names.indexOf(value))
                        Binding {
                            target: profiles
                            property: "currentValue"
                            value: root.store.current.name
                        }
                    }
                    Row {
                        visible: !root.operation
                        spacing: Theme.spacingM
                        DankActionButton {
                            iconName: "add"
                            tooltipText: I18n.tr("New profile")
                            onClicked: root.begin("new")
                        }
                        DankActionButton {
                            iconName: "content_copy"
                            tooltipText: I18n.tr("Duplicate profile")
                            onClicked: root.begin("copy")
                        }
                        DankActionButton {
                            iconName: "edit"
                            tooltipText: I18n.tr("Rename profile")
                            onClicked: root.begin("rename")
                        }
                        DankActionButton {
                            iconName: "delete"
                            enabled: root.store.names.length > 1
                            iconColor: Theme.error
                            tooltipText: I18n.tr("Delete profile")
                            onClicked: root.begin("delete")
                        }
                    }
                    Column {
                        width: parent.width
                        spacing: Theme.spacingXS
                        visible: !!root.operation && root.operation !== "reset"
                        StyledText {
                            text: root.operation === "delete" ? I18n.tr("Delete this profile?") : root.operation === "rename" ? I18n.tr("Rename profile") : root.operation === "copy" ? I18n.tr("Duplicate profile") : I18n.tr("New profile")
                            color: root.operation === "delete" ? Theme.error : Theme.surfaceText
                        }
                        DankTextField {
                            id: profileName
                            width: parent.width
                            visible: root.operation !== "delete"
                            maximumLength: 48
                            placeholderText: I18n.tr("Profile name")
                            onAccepted: if (root.unique) root.apply()
                        }
                        Row {
                            spacing: Theme.spacingS
                            DankButton {
                                text: root.operation === "delete" ? I18n.tr("Delete") : I18n.tr("Save")
                                enabled: root.operation === "delete" || root.unique
                                onClicked: root.apply()
                            }
                            DankButton {
                                text: I18n.tr("Cancel")
                                onClicked: root.operation = ""
                            }
                        }
                    }
                    DankButton {
                        visible: !root.operation
                        text: I18n.tr("Reset panel preferences")
                        onClicked: root.operation = "reset"
                    }
                    Column {
                        width: parent.width
                        visible: root.operation === "reset"
                        spacing: Theme.spacingS
                        StyledText {
                            width: parent.width
                            text: I18n.tr("Reset appearance and behavior? Widgets and columns will be kept.")
                        }
                        Row {
                            spacing: Theme.spacingS
                            DankButton { text: I18n.tr("Reset"); onClicked: root.apply() }
                            DankButton { text: I18n.tr("Cancel"); onClicked: root.operation = "" }
                        }
                    }
                }
                Column {
                    width: parent.width
                    visible: root.page === 1
                    spacing: Theme.spacingS
                    Measure { field: "minColumns"; label: I18n.tr("Minimum width"); columns: true; high: root.limits.maxColumns }
                    Measure { field: "maxColumns"; label: I18n.tr("Maximum width"); columns: true; low: root.limits.minColumns; high: root.limits.cap }
                    Measure { field: "minHeight"; label: I18n.tr("Minimum height"); high: root.limits.maxHeight; low: Math.min(220, high) }
                    Measure { field: "maxHeight"; label: I18n.tr("Maximum height"); low: Math.min(root.prefs.minHeight ?? 220, high); high: root.limits.maximum }
                    Measure { field: "drawerWidth"; label: I18n.tr("Settings width"); high: root.limits.drawerWidth }
                    FieldTitle { field: "drawerSide"; label: I18n.tr("Settings side") }
                    DankDropdown {
                        id: sidePicker
                        width: parent.width
                        readonly property var sides: ["auto", "left", "right"]
                        options: [I18n.tr("Automatic"), I18n.tr("Left"), I18n.tr("Right")]
                        onValueChanged: value => root.store.setOption("drawerSide", sides[sidePicker.options.indexOf(value)])
                        Binding {
                            target: sidePicker
                            property: "currentValue"
                            value: sidePicker.options[sidePicker.sides.indexOf(root.prefs.drawerSide)] ?? ""
                        }
                    }
                    Switch { field: "resizeHandles"; text: I18n.tr("Panel resize handles") }
                }
                Column {
                    width: parent.width
                    visible: root.page === 2
                    spacing: Theme.spacingS
                    Measure { field: "rowHeight"; label: I18n.tr("Row height") }
                    Measure { field: "compactWidth"; label: I18n.tr("Compact below") }
                    Switch { field: "animateGrid"; text: I18n.tr("Animate widget movement") }
                    Switch { field: "compactSliders"; text: I18n.tr("Compact slider rows") }
                    Measure { field: "sliderHeight"; label: I18n.tr("Slider height"); visible: root.prefs.compactSliders }
                    Heading { text: I18n.tr("Visible widgets") }
                    StyledText {
                        width: parent.width
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        text: I18n.tr("Hidden widgets stay in the editor.")
                    }
                    Repeater {
                        model: root.page === 2 ? SettingsData.controlCenterWidgets.length : 0
                        delegate: Row {
                            id: entry
                            width: parent.width
                            required property int index
                            readonly property var widget: SettingsData.controlCenterWidgets[index]
                            readonly property var definition: root.catalog.find(w => w.id === widget?.id)
                            DankToggle {
                                width: parent.width - restoreVisibility.width
                                text: entry.widget?.customName || entry.definition?.text || entry.widget?.id || ""
                                description: entry.widget?.mountPath || entry.widget?.deviceName || (entry.definition?.allowMultiple ? "#" + (entry.index + 1) : "")
                                checked: entry.widget?.enabled !== false
                                onToggled: value => root.setWidgetEnabled(entry.index, value)
                            }
                            ResetButton {
                                id: restoreVisibility
                                anchors.verticalCenter: parent.verticalCenter
                                enabled: entry.widget?.enabled === false
                                onClicked: root.setWidgetEnabled(entry.index, true)
                            }
                        }
                    }
                }
                Column {
                    width: parent.width
                    visible: root.page === 3
                    spacing: Theme.spacingS
                    Switch { field: "sync"; text: I18n.tr("Sync to global settings") }
                    Column {
                        width: parent.width
                        spacing: Theme.spacingS
                        enabled: !root.style.sync
                        opacity: enabled ? 1 : 0.45

                        Switch { field: "showBackground"; text: I18n.tr("Panel background enabled") }
                        Switch { field: "blur"; text: I18n.tr("Allow background blur") }
                        Switch { field: "shadow"; text: I18n.tr("Panel shadow") }
                        FieldTitle { field: "accent"; label: I18n.tr("Tile color") }
                        Palette {
                            field: "accent"
                            selected: Theme.ccAccentMode
                            choices: ["primary", "primaryContainer", "secondary", "surfaceVariant"]
                        }
                        FieldTitle { field: "background"; label: I18n.tr("Panel background") }
                        Palette {
                            field: "background"
                            selected: Theme.ccStyle?.background ?? "auto"
                            choices: ["auto", "surface", "surfaceContainer", "surfaceContainerHigh", "primaryContainer"]
                        }
                        Measure { field: "opacity"; label: I18n.tr("Panel opacity"); low: 0; high: 100; unit: "%"; effective: root.style.opacity ?? Math.round(Theme.popupTransparency * 100) }
                        Measure { field: "widgetOpacity"; label: I18n.tr("Widget opacity"); low: 20; high: 100; unit: "%"; effective: root.style.widgetOpacity ?? 100 }
                        Measure { field: "drawerOpacity"; label: I18n.tr("Settings opacity"); low: 20; high: 100; unit: "%"; effective: root.style.drawerOpacity ?? 100 }
                        Switch { field: "showBorder"; text: I18n.tr("Show panel border"); fallback: SettingsData.blurBorderEnabled }
                        Measure { field: "borderWidth"; label: I18n.tr("Border thickness"); low: 1; high: 8; effective: root.style.borderWidth ?? 1 }
                        Measure { field: "borderOpacity"; label: I18n.tr("Border opacity"); low: 0; high: 100; unit: "%"; effective: root.style.borderOpacity ?? Math.round(SettingsData.blurBorderOpacity * 100) }
                        Measure { field: "outerRadius"; label: I18n.tr("Panel radius"); low: 0; high: 48; effective: root.style.outerRadius ?? Math.min(48, Theme.cornerRadius) }
                        Measure { field: "innerRadius"; label: I18n.tr("Inner radius"); low: 0; high: 28; effective: root.style.innerRadius ?? Theme.ccRadius }
                        Measure { field: "innerPadding"; label: I18n.tr("Control padding"); low: 0; high: 20; effective: root.style.innerPadding ?? Theme.spacingS }
                        Measure { field: "innerGap"; label: I18n.tr("Control spacing"); low: 0; high: 20; effective: root.style.innerGap ?? Theme.spacingM }
                        Measure { field: "gap"; label: I18n.tr("Spacing"); low: 4; high: 16; effective: Theme.ccGap }
                        Measure { field: "padding"; label: I18n.tr("Padding"); low: 6; high: 24; effective: Theme.ccPadding }
                        Measure { field: "radius"; label: I18n.tr("Corner radius"); low: 0; high: 28; effective: Theme.ccRadius }
                    }
                }
                Column {
                    width: parent.width
                    visible: root.page === 4
                    spacing: Theme.spacingS
                    Switch { field: "showScrollbar"; text: I18n.tr("Panel scrollbar") }
                    Switch { field: "showEditorScrollbar"; text: I18n.tr("Editor scrollbars") }
                    Switch { field: "showDetailScrollbar"; text: I18n.tr("Detail scrollbars") }
                    Measure { field: "wheelStep"; label: I18n.tr("Mouse wheel step") }
                }
                Column {
                    width: parent.width
                    visible: root.page === 5
                    spacing: Theme.spacingS
                    Switch { field: "scrollLabels"; text: I18n.tr("Scroll long widget labels") }
                    Switch { field: "scrollMedia"; text: I18n.tr("Scroll long media titles and names") }
                    Measure { field: "textSpeed"; label: I18n.tr("Speed"); unit: " px/s" }
                    Measure { field: "textGap"; label: I18n.tr("Gap between repeats") }
                    Measure { field: "textDelay"; label: I18n.tr("Initial delay"); unit: " ms"; increment: 100 }
                }
            }
        }
    }
}
