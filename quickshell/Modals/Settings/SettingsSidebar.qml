pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets

Rectangle {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    property int currentIndex: 0
    property real searchLeftInset: 0
    property real searchRightInset: 0
    property real searchControlsHeight: 0
    readonly property real searchVerticalInset: Math.max(0, (searchControlsHeight - searchField.height) / 2)
    property var parentModal: null

    signal tabChangeRequested(int tabIndex)
    property string _expandedIds: ","
    property string _collapsedIds: ","
    property string _autoExpandedIds: ","
    property bool searchActive: searchField.text.length > 0
    property int searchSelectedIndex: 0
    property int keyboardHighlightIndex: -1
    readonly property int navigationStateDuration: Theme.currentAnimationSpeed === AnimationSettings.AnimationSpeed.None ? 0 : Anims.settingsNavigationStateDuration

    function focusSearch() {
        searchField.forceActiveFocus();
    }

    function highlightNext() {
        var flatItems = getFlatNavigableItems();
        if (flatItems.length === 0)
            return;
        var currentPos = flatItems.findIndex(item => item.tabIndex === keyboardHighlightIndex);
        if (currentPos === -1) {
            currentPos = flatItems.findIndex(item => item.tabIndex === currentIndex);
        }
        var nextPos = (currentPos + 1) % flatItems.length;
        keyboardHighlightIndex = flatItems[nextPos].tabIndex;
        autoExpandForTab(keyboardHighlightIndex);
    }

    function highlightPrevious() {
        var flatItems = getFlatNavigableItems();
        if (flatItems.length === 0)
            return;
        var currentPos = flatItems.findIndex(item => item.tabIndex === keyboardHighlightIndex);
        if (currentPos === -1) {
            currentPos = flatItems.findIndex(item => item.tabIndex === currentIndex);
        }
        var prevPos = (currentPos - 1 + flatItems.length) % flatItems.length;
        keyboardHighlightIndex = flatItems[prevPos].tabIndex;
        autoExpandForTab(keyboardHighlightIndex);
    }

    function ensureRowVisible(item) {
        if (!item || sidebarFlickable.height <= 0)
            return;
        const itemY = item.mapToItem(sidebarFlickable.contentItem, 0, 0).y;
        const viewH = sidebarFlickable.height;
        if (itemY >= sidebarFlickable.contentY && itemY + item.height <= sidebarFlickable.contentY + viewH)
            return;
        sidebarFlickable.contentY = Math.max(0, Math.min(itemY - viewH / 4, sidebarFlickable.contentHeight - viewH));
    }

    function selectHighlighted() {
        if (keyboardHighlightIndex < 0)
            return;
        var oldIndex = currentIndex;
        var newIndex = keyboardHighlightIndex;
        tabChangeRequested(newIndex);
        autoCollapseIfNeeded(oldIndex, newIndex);
        keyboardHighlightIndex = -1;
        Qt.callLater(searchField.forceActiveFocus);
    }

    readonly property var categoryStructure: SettingsTabs.structure

    function leaveHiddenTab(tabIndex) {
        if (currentIndex !== tabIndex)
            return;
        tabChangeRequested(resolveTabIndex("topbar"));
    }

    Connections {
        target: SettingsData

        function onFrameEnabledChanged() {
            if (!SettingsData.frameEnabled)
                root.leaveHiddenTab(33);
        }

        function onIslandBarConfigsChanged() {
            if (SettingsData.islandBarConfigs.length === 0)
                root.leaveHiddenTab(46);
        }
    }

    function isItemVisible(item) {
        if (item.dmsOnly && !NetworkService.networkAvailable)
            return false;
        if (item.cupsOnly && !CupsService.cupsAvailable)
            return false;
        if (item.shortcutsOnly && !KeybindsService.available)
            return false;
        if (item.soundsOnly && !AudioService.soundsAvailable)
            return false;
        if (item.hyprlandNiriOnly && !CompositorService.isNiri && !CompositorService.isHyprland)
            return false;
        if (item.windowRulesCapable && !CompositorService.isNiri && !CompositorService.isHyprland && !CompositorService.isMango)
            return false;
        if (item.layoutCapable && !CompositorService.isNiri && !CompositorService.isHyprland && !CompositorService.isMango)
            return false;
        if (item.niriOnly && !CompositorService.isNiri)
            return false;
        if (item.clipboardOnly && (!DMSService.isConnected || DMSService.apiVersion < 23))
            return false;
        if (item.updaterOnly && !SystemUpdateService.sysupdateAvailable)
            return false;
        if (item.greeterOnly && !GreeterService.available)
            return false;
        if (item.autostartOnly && !DesktopService.autostartAvailable)
            return false;
        if (item.frameOnly && !SettingsData.frameEnabled)
            return false;
        if (item.islandOnly && SettingsData.islandBarConfigs.length === 0)
            return false;
        if (item.cellularOnly && (NetworkService.cellularDevices?.length ?? 0) === 0)
            return false;
        return true;
    }

    function hasVisibleChildren(category) {
        if (!category.children)
            return false;
        return category.children.some(child => isItemVisible(child));
    }

    function isCategoryVisible(category) {
        if (category.separator)
            return true;
        if (!isItemVisible(category))
            return false;
        if (category.children && !hasVisibleChildren(category))
            return false;
        return true;
    }

    function _setExpanded(id, expanded) {
        var marker = "," + id + ",";
        if (expanded) {
            if (_expandedIds.indexOf(marker) < 0)
                _expandedIds = _expandedIds + id + ",";
            _collapsedIds = _collapsedIds.replace(marker, ",");
        } else {
            _expandedIds = _expandedIds.replace(marker, ",");
            if (_collapsedIds.indexOf(marker) < 0)
                _collapsedIds = _collapsedIds + id + ",";
        }
        SessionData.setSettingsSidebarState(_expandedIds, _collapsedIds);
    }

    function _setAutoExpanded(id, value) {
        var marker = "," + id + ",";
        if (value) {
            if (_autoExpandedIds.indexOf(marker) < 0)
                _autoExpandedIds = _autoExpandedIds + id + ",";
        } else {
            _autoExpandedIds = _autoExpandedIds.replace(marker, ",");
        }
    }

    function _isAutoExpanded(id) {
        return _autoExpandedIds.indexOf("," + id + ",") >= 0;
    }

    function toggleCategory(categoryId) {
        _setExpanded(categoryId, !isCategoryExpanded(categoryId));
        _setAutoExpanded(categoryId, false);
    }

    function isCategoryExpanded(categoryId) {
        if (_collapsedIds.indexOf("," + categoryId + ",") >= 0)
            return false;
        if (_expandedIds.indexOf("," + categoryId + ",") >= 0)
            return true;
        var category = categoryStructure.find(cat => cat.id === categoryId);
        if (category && category.collapsedByDefault)
            return false;
        return true;
    }

    function isChildActive(category) {
        if (!category.children)
            return false;
        return category.children.some(child => child.tabIndex === currentIndex);
    }

    function findParentCategory(tabIndex) {
        for (var i = 0; i < categoryStructure.length; i++) {
            var cat = categoryStructure[i];
            if (cat.children) {
                for (var j = 0; j < cat.children.length; j++) {
                    if (cat.children[j].tabIndex === tabIndex) {
                        return cat;
                    }
                }
            }
        }
        return null;
    }

    function autoExpandForTab(tabIndex) {
        var parent = findParentCategory(tabIndex);
        if (!parent)
            return;

        if (!isCategoryExpanded(parent.id)) {
            _setExpanded(parent.id, true);
            _setAutoExpanded(parent.id, true);
        }
    }

    function autoCollapseIfNeeded(oldTabIndex, newTabIndex) {
        var oldParent = findParentCategory(oldTabIndex);
        var newParent = findParentCategory(newTabIndex);

        if (oldParent && oldParent !== newParent && _isAutoExpanded(oldParent.id)) {
            _setExpanded(oldParent.id, false);
            _setAutoExpanded(oldParent.id, false);
        }
    }

    function navigateNext() {
        var flatItems = getFlatNavigableItems();
        var currentPos = flatItems.findIndex(item => item.tabIndex === currentIndex);
        var oldIndex = currentIndex;
        var newIndex;
        if (currentPos === -1) {
            newIndex = flatItems[0]?.tabIndex ?? 0;
        } else {
            var nextPos = (currentPos + 1) % flatItems.length;
            newIndex = flatItems[nextPos].tabIndex;
        }
        tabChangeRequested(newIndex);
        autoCollapseIfNeeded(oldIndex, newIndex);
        autoExpandForTab(newIndex);
    }

    function navigatePrevious() {
        var flatItems = getFlatNavigableItems();
        var currentPos = flatItems.findIndex(item => item.tabIndex === currentIndex);
        var oldIndex = currentIndex;
        var newIndex;
        if (currentPos === -1) {
            newIndex = flatItems[0]?.tabIndex ?? 0;
        } else {
            var prevPos = (currentPos - 1 + flatItems.length) % flatItems.length;
            newIndex = flatItems[prevPos].tabIndex;
        }
        tabChangeRequested(newIndex);
        autoCollapseIfNeeded(oldIndex, newIndex);
        autoExpandForTab(newIndex);
    }

    function getFlatNavigableItems() {
        var items = [];
        for (var i = 0; i < categoryStructure.length; i++) {
            var cat = categoryStructure[i];
            if (cat.separator || !isCategoryVisible(cat))
                continue;

            if (cat.tabIndex !== undefined && (!cat.children || cat.hideChildrenInSidebar === true)) {
                items.push(cat);
            }

            if (cat.children && cat.hideChildrenInSidebar !== true) {
                for (var j = 0; j < cat.children.length; j++) {
                    var child = cat.children[j];
                    if (isItemVisible(child)) {
                        items.push(child);
                    }
                }
            }
        }
        return items;
    }

    function resolveTabIndex(name: string): int {
        if (!name)
            return -1;

        var normalized = name.toLowerCase().replace(/[_\-\s]/g, "");
        if (normalized === "compositor")
            normalized = "workspaces";
        else if (normalized === "networkwifi")
            normalized = "wifi";
        else if (normalized === "dock")
            normalized = "desktopdock";
        else if (normalized === "notifications")
            normalized = "notification";
        else if (normalized === "launcher")
            normalized = "spotlight";
        else if (normalized === "audio")
            normalized = "sound";
        else if (normalized === "displays")
            normalized = "display";
        else if (normalized === "personalization")
            normalized = "appearance";
        else if (normalized === "bar")
            normalized = "topbar";
        else if (normalized === "networkstatus" || normalized === "networkethernet" || normalized === "networkvpn" || normalized === "networkcellular")
            normalized = "network";

        for (var i = 0; i < categoryStructure.length; i++) {
            var cat = categoryStructure[i];
            if (cat.separator)
                continue;

            var catId = (cat.id || "").toLowerCase().replace(/[_\-\s]/g, "");
            if (catId === normalized) {
                if (cat.tabIndex !== undefined)
                    return cat.tabIndex;
                if (cat.children && cat.children.length > 0)
                    return cat.children[0].tabIndex;
            }

            if (cat.children) {
                for (var j = 0; j < cat.children.length; j++) {
                    var child = cat.children[j];
                    var childId = (child.id || "").toLowerCase().replace(/[_\-\s]/g, "");
                    if (childId === normalized)
                        return child.tabIndex;
                }
            }
        }
        return -1;
    }

    property real __maxTextWidth: Math.max(__m1.advanceWidth, __m2.advanceWidth, __m3.advanceWidth, __m4.advanceWidth, __m5.advanceWidth, __m6.advanceWidth)
    property real __calculatedWidth: Math.max(270, __maxTextWidth + Theme.iconSize * 2 + Theme.spacingM * 4 + Theme.spacingS * 2)

    implicitWidth: Math.max(SettingsData.settingsSidebarWidth, __calculatedWidth)
    width: Math.max(SettingsData.settingsSidebarWidth, __calculatedWidth)
    height: parent.height
    color: SettingsData.settingsSidebarBgColor !== "default" ? Qt.color(SettingsData.settingsSidebarBgColor) : Theme.floatingWindowSurfaceHigh
    radius: SettingsData.settingsSidebarRadius
    border.color: SettingsData.settingsSidebarBorderColor !== "default" ? Qt.color(SettingsData.settingsSidebarBorderColor) : Theme.outlineMedium
    border.width: SettingsData.settingsSidebarBorderWidth

    Component.onCompleted: {
        root._expandedIds = SessionData.settingsSidebarExpandedIds;
        root._collapsedIds = SessionData.settingsSidebarCollapsedIds;
        GreeterService.refresh();
    }

    // An inherited style name such as "Regular" takes precedence over the selected weight.
    component SidebarMetrics: StyledTextMetrics {
        font.family: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : Theme.fontFamily
        font.styleName: ""
        font.pixelSize: (SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : Theme.fontSizeMedium) * (SettingsData.settingsSidebarFontScale >= 0 ? SettingsData.settingsSidebarFontScale : 1)
        font.weight: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
    }

    SidebarMetrics {
        id: __m1
        text: I18n.tr("Widgets & Notifications")
    }
    SidebarMetrics {
        id: __m2
        text: I18n.tr("Typography & Motion")
    }
    SidebarMetrics {
        id: __m3
        text: I18n.tr("Keyboard Shortcuts")
    }
    SidebarMetrics {
        id: __m4
        text: I18n.tr("Power & Security")
    }
    SidebarMetrics {
        id: __m5
        text: I18n.tr("Dock & Launcher")
    }
    SidebarMetrics {
        id: __m6
        text: I18n.tr("Personalization")
    }

    function selectSearchResult(result) {
        if (!result)
            return;
        if (result.section) {
            SettingsSearchService.navigateToSection(result.section);
        }
        var oldIndex = root.currentIndex;
        tabChangeRequested(result.tabIndex);
        autoCollapseIfNeeded(oldIndex, result.tabIndex);
        autoExpandForTab(result.tabIndex);
        if (result.runtimeType === "plugin" && result.runtimeId && root.parentModal?.openPluginSettings)
            root.parentModal.openPluginSettings(result.runtimeId);
        keyboardHighlightIndex = -1;
        Qt.callLater(searchField.forceActiveFocus);
    }

    function navigateSearchResults(delta) {
        if (SettingsSearchService.results.length === 0)
            return;
        searchSelectedIndex = Math.max(0, Math.min(searchSelectedIndex + delta, SettingsSearchService.results.length - 1));
        Qt.callLater(ensureSearchResultVisible);
    }

    function ensureSearchResultVisible() {
        const result = searchResultsRepeater.itemAt(searchSelectedIndex);
        const contentItem = sidebarFlickable.contentItem;
        if (!result || !contentItem)
            return;

        const mapped = result.mapToItem(contentItem, 0, 0);
        const margin = Theme.spacingS;
        const top = mapped.y;
        const bottom = top + result.height;
        const maxContentY = Math.max(0, sidebarFlickable.contentHeight - sidebarFlickable.height);
        if (top < sidebarFlickable.contentY + margin) {
            sidebarFlickable.contentY = Math.max(0, top - margin);
        } else if (bottom > sidebarFlickable.contentY + sidebarFlickable.height - margin) {
            sidebarFlickable.contentY = Math.min(maxContentY, bottom - sidebarFlickable.height + margin);
        }
    }

    DankTextField {
        id: searchField
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Math.max(Theme.spacingM, SettingsData.settingsSidebarPaddingH) + root.searchLeftInset
        anchors.rightMargin: Math.max(Theme.spacingM, SettingsData.settingsSidebarPaddingH) + root.searchRightInset
        anchors.topMargin: Math.max(Theme.spacingM, SettingsData.settingsSidebarPaddingV, Theme.spacingS + root.searchVerticalInset)
        height: Math.max(36, Theme.fontSizeMedium + 22)
        cornerRadius: height / 2
        topPadding: Theme.spacingXS
        bottomPadding: Theme.spacingXS
        backgroundColor: Theme.withAlpha(Theme.surfaceText, Theme.isLightMode ? 0.06 : 0.09)
        normalBorderColor: Theme.withAlpha(Theme.surfaceText, 0.1)
        focusedBorderColor: Theme.withAlpha(Theme.primary, 0.75)
        focusedBorderWidth: 1
        placeholderColor: Theme.surfaceVariantText
        placeholderText: I18n.tr("Search")
        hidePlaceholderOnFocus: false
        leftIconName: "search"
        leftIconSize: Theme.iconSize - 4
        showClearButton: text.length > 0
        onTextChanged: {
            root.keyboardHighlightIndex = -1;
            SettingsSearchService.search(text);
            root.searchSelectedIndex = 0;
            sidebarFlickable.contentY = 0;
            Qt.callLater(root.ensureSearchResultVisible);
        }
        keyForwardTargets: [keyHandler]

        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.IBeamCursor
            onClicked: root.focusSearch()
        }

        Item {
            id: keyHandler
            function navNext() {
                if (root.searchActive) {
                    root.navigateSearchResults(1);
                } else {
                    root.highlightNext();
                }
            }
            function navPrev() {
                if (root.searchActive) {
                    root.navigateSearchResults(-1);
                } else {
                    root.highlightPrevious();
                }
            }
            function navSelect() {
                if (root.searchActive && SettingsSearchService.results.length > 0) {
                    root.selectSearchResult(SettingsSearchService.results[root.searchSelectedIndex]);
                } else if (root.keyboardHighlightIndex >= 0) {
                    root.selectHighlighted();
                }
            }
            Keys.onDownPressed: event => {
                navNext();
                event.accepted = true;
            }
            Keys.onUpPressed: event => {
                navPrev();
                event.accepted = true;
            }
            Keys.onTabPressed: event => {
                navNext();
                event.accepted = true;
            }
            Keys.onBacktabPressed: event => {
                navPrev();
                event.accepted = true;
            }
            Keys.onReturnPressed: event => {
                navSelect();
                event.accepted = true;
            }
            Keys.onEscapePressed: event => {
                if (root.searchActive) {
                    searchField.text = "";
                    SettingsSearchService.clear();
                } else {
                    root.keyboardHighlightIndex = -1;
                }
                event.accepted = true;
            }
        }
    }

    DankFlickable {
        id: sidebarFlickable
        anchors.top: searchField.bottom
        anchors.topMargin: Theme.spacingS + root.searchVerticalInset
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        contentHeight: sidebarColumn.height
        scrollbarEnabled: SettingsData.settingsShowSidebarScrollbar

        Column {
            id: sidebarColumn
            width: parent.width
            leftPadding: SettingsData.settingsSidebarPaddingH
            rightPadding: SettingsData.settingsSidebarPaddingH
            bottomPadding: SettingsData.settingsSidebarPaddingV
            spacing: SettingsData.settingsSidebarSpacing

            ProfileSection {
                id: profile
                width: parent.width - parent.leftPadding - parent.rightPadding
                visible: !root.searchActive
                selected: root.currentIndex === SettingsTabs.profile.tabIndex
                highlighted: root.keyboardHighlightIndex === SettingsTabs.profile.tabIndex
                onHighlightedChanged: {
                    if (highlighted)
                        Qt.callLater(root.ensureRowVisible, profile);
                }
                onClicked: {
                    root.keyboardHighlightIndex = SettingsTabs.profile.tabIndex;
                    root.selectHighlighted();
                }
            }

            Column {
                id: searchResultsColumn
                width: parent.width - parent.leftPadding - parent.rightPadding
                spacing: Theme.spacingXXS
                visible: root.searchActive

                Item {
                    width: parent.width
                    height: Theme.spacingS
                }

                Repeater {
                    id: searchResultsRepeater
                    model: ScriptModel {
                        values: SettingsSearchService.results
                    }

                    Rectangle {
                        id: resultDelegate
                        required property int index
                        required property var modelData

                        width: searchResultsColumn.width
                        height: resultContent.height + Theme.spacingM * 2
                        radius: Theme.cornerRadius
                        color: {
                            if (root.searchSelectedIndex === index)
                                return Theme.buttonBg;
                            if (resultMouseArea.containsMouse)
                                return Theme.surfaceHover;
                            return "transparent";
                        }

                        DankRipple {
                            id: resultRipple
                            rippleColor: root.searchSelectedIndex === resultDelegate.index ? Theme.buttonText : Theme.surfaceText
                            cornerRadius: resultDelegate.radius
                            animationDuration: Anims.settingsNavigationRippleDuration
                        }

                        Row {
                            id: resultContent
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spacingM
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spacingM
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.spacingM

                            SettingsSidebarIcon {
                                svgSource: ""
                                fallbackIcon: resultDelegate.modelData.icon || "settings"
                                isActive: root.searchSelectedIndex === resultDelegate.index
                                isChild: false
                            }

                            Column {
                                width: parent.width - Theme.iconSize - Theme.spacingM
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spacingXXS

                                StyledText {
                                    text: resultDelegate.modelData.label
                                    font.family: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : Theme.fontFamily
                                    font.styleName: ""
                                    font.pixelSize: Math.max(0, SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : Theme.fontSizeMedium) * (SettingsData.settingsSidebarFontScale >= 0 ? SettingsData.settingsSidebarFontScale : 1.0)
                                    font.weight: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
                                    color: root.searchSelectedIndex === resultDelegate.index ? Theme.buttonText : Theme.surfaceText
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                    horizontalAlignment: Text.AlignLeft
                                }

                                StyledText {
                                    text: resultDelegate.modelData.category
                                    font.family: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : Theme.fontFamily
                                    font.styleName: ""
                                    font.pixelSize: Math.max(0, Math.max(0, SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : Theme.fontSizeSmall) - 1) * (SettingsData.settingsSidebarFontScale >= 0 ? SettingsData.settingsSidebarFontScale : 1.0)
                                    font.weight: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
                                    color: root.searchSelectedIndex === resultDelegate.index ? Theme.withAlpha(Theme.buttonText, 0.7) : Theme.surfaceVariantText
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                    horizontalAlignment: Text.AlignLeft
                                }
                            }
                        }

                        MouseArea {
                            id: resultMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => resultRipple.trigger(mouse.x, mouse.y)
                            onClicked: root.selectSearchResult(resultDelegate.modelData)
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: root.navigationStateDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Anims.expressiveEffects
                            }
                        }
                    }
                }

                StyledText {
                    width: parent.width
                    text: I18n.tr("No matches")
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    horizontalAlignment: Text.AlignHCenter
                    visible: searchField.text.length > 0 && SettingsSearchService.results.length === 0
                    topPadding: Theme.spacingM
                }
            }

            Item {
                width: parent.width - parent.leftPadding - parent.rightPadding
                height: Theme.spacingXS
                visible: !root.searchActive
            }

            Repeater {
                model: root.categoryStructure.filter(category => category.id !== SettingsTabs.profile.id)

                delegate: Column {
                    id: categoryDelegate
                    required property int index
                    required property var modelData

                    width: parent.width - parent.leftPadding - parent.rightPadding
                    visible: !root.searchActive && root.isCategoryVisible(modelData)
                    spacing: Theme.spacingXXS

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.outline
                        opacity: 0.15
                        visible: categoryDelegate.modelData.separator === true
                    }

                    Item {
                        width: parent.width
                        height: Theme.spacingS
                        visible: categoryDelegate.modelData.separator === true
                    }

                    Rectangle {
                        id: categoryRow
                        width: parent.width
                        height: Math.max(SettingsData.settingsSidebarIconSizeCat, SettingsData.settingsCardTitleFontSize) + SettingsData.settingsSidebarSpacing * 2
                        radius: SettingsData.settingsSidebarRadius
                        visible: categoryDelegate.modelData.separator !== true

                        readonly property bool hasTab: categoryDelegate.modelData.tabIndex !== undefined && (!categoryDelegate.modelData.children || categoryDelegate.modelData.hideChildrenInSidebar === true)
                        readonly property bool isActive: (hasTab && root.currentIndex === categoryDelegate.modelData.tabIndex) || (categoryDelegate.modelData.hideChildrenInSidebar === true && root.isChildActive(categoryDelegate.modelData))
                        readonly property bool isHighlighted: hasTab && root.keyboardHighlightIndex === categoryDelegate.modelData.tabIndex
                        onIsHighlightedChanged: {
                            if (isHighlighted)
                                Qt.callLater(root.ensureRowVisible, categoryRow);
                        }

                        color: {
                            if (isActive)
                                return Theme.buttonBg;
                            if (isHighlighted)
                                return Theme.buttonHover;
                            if (categoryMouseArea.containsMouse)
                                return Theme.surfaceHover;
                            return "transparent";
                        }

                        DankRipple {
                            id: categoryRipple
                            rippleColor: categoryRow.isActive ? Theme.buttonText : Theme.surfaceText
                            cornerRadius: categoryRow.radius
                            animationDuration: Anims.settingsNavigationRippleDuration
                        }

                        Row {
                            id: categoryRowContent
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spacingM
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: SettingsData.settingsSidebarSpacing

                            SettingsSidebarIcon {
                                svgSource: categoryDelegate.modelData.svgIcon || ""
                                fallbackIcon: categoryDelegate.modelData.icon || ""
                                isActive: categoryRow.isActive
                                isChild: false
                                size: SettingsData.settingsSidebarIconSizeCat
                            }

                            StyledText {
                                text: categoryDelegate.modelData.text || ""
                                font.family: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : Theme.fontFamily
                                font.styleName: ""
                                font.pixelSize: Math.max(0, SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : Theme.fontSizeMedium) * (SettingsData.settingsSidebarFontScale >= 0 ? SettingsData.settingsSidebarFontScale : 1.0)
                                font.weight: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
                                color: categoryRow.isActive ? Theme.buttonText : (SettingsData.settingsSidebarFontColor !== "default" ? Qt.color(SettingsData.settingsSidebarFontColor) : Theme.surfaceText)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        DankIcon {
                            id: expandIcon
                            name: root.isCategoryExpanded(categoryDelegate.modelData.id) ? "expand_less" : "expand_more"
                            size: SettingsData.settingsSidebarIconSizeCat - 4
                            color: SettingsData.settingsSidebarFontColor !== "default" ? Qt.color(SettingsData.settingsSidebarFontColor) : Theme.surfaceVariantText
                            anchors.right: parent.right
                            anchors.rightMargin: SettingsData.settingsSidebarSpacing
                            anchors.verticalCenter: parent.verticalCenter
                            visible: categoryDelegate.modelData.children !== undefined && categoryDelegate.modelData.children.length > 0 && categoryDelegate.modelData.hideChildrenInSidebar !== true
                        }

                        MouseArea {
                            id: categoryMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => categoryRipple.trigger(mouse.x, mouse.y)
                            onClicked: {
                                root.keyboardHighlightIndex = -1;
                                if (categoryDelegate.modelData.children && categoryDelegate.modelData.hideChildrenInSidebar !== true) {
                                    root.toggleCategory(categoryDelegate.modelData.id);
                                } else if (categoryDelegate.modelData.tabIndex !== undefined) {
                                    root.tabChangeRequested(categoryDelegate.modelData.tabIndex);
                                }
                                Qt.callLater(searchField.forceActiveFocus);
                            }
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: root.navigationStateDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Anims.expressiveEffects
                            }
                        }
                    }

                    Column {
                        id: childrenColumn
                        width: parent.width
                        spacing: Theme.spacingXXS
                        visible: categoryDelegate.modelData.children !== undefined && root.isCategoryExpanded(categoryDelegate.modelData.id) && categoryDelegate.modelData.hideChildrenInSidebar !== true
                        clip: true

                        Repeater {
                            model: categoryDelegate.modelData.children || []

                            delegate: Rectangle {
                                id: childDelegate
                                required property int index
                                required property var modelData

                                readonly property bool isActive: root.currentIndex === modelData.tabIndex
                                readonly property bool isHighlighted: root.keyboardHighlightIndex === modelData.tabIndex
                                onIsHighlightedChanged: {
                                    if (isHighlighted)
                                        Qt.callLater(root.ensureRowVisible, childDelegate);
                                }

                                width: childrenColumn.width
                                height: Math.max(SettingsData.settingsSidebarIconSizeChild - 4, SettingsData.settingsCardTextFontSize + 1) + SettingsData.settingsSidebarSpacing * 2
                                radius: SettingsData.settingsSidebarRadius
                                visible: root.isItemVisible(modelData)
                                color: {
                                    if (isActive)
                                        return Theme.buttonBg;
                                    if (isHighlighted)
                                        return Theme.buttonHover;
                                    if (childMouseArea.containsMouse)
                                        return Theme.surfaceHover;
                                    return "transparent";
                                }

                                DankRipple {
                                    id: childRipple
                                    rippleColor: childDelegate.isActive ? Theme.buttonText : Theme.surfaceText
                                    cornerRadius: childDelegate.radius
                                    animationDuration: Anims.settingsNavigationRippleDuration
                                }

                                Row {
                                    id: childRowContent
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.spacingL + Theme.spacingM
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: SettingsData.settingsSidebarSpacing

                                    SettingsSidebarIcon {
                                        svgSource: childDelegate.modelData.svgIcon || ""
                                        fallbackIcon: childDelegate.modelData.icon || ""
                                        isActive: childDelegate.isActive
                                        isChild: true
                                        size: SettingsData.settingsSidebarIconSizeChild
                                    }

                                    StyledText {
                                        text: childDelegate.modelData.text || ""
                                        font.family: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : Theme.fontFamily
                                        font.styleName: ""
                                        font.pixelSize: Math.max(0, SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : Theme.fontSizeSmall) * (SettingsData.settingsSidebarFontScale >= 0 ? SettingsData.settingsSidebarFontScale : 1.0)
                                        font.weight: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
                                        color: childDelegate.isActive ? Theme.buttonText : (SettingsData.settingsSidebarFontColor !== "default" ? Qt.color(SettingsData.settingsSidebarFontColor) : Theme.surfaceText)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    id: childMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: mouse => childRipple.trigger(mouse.x, mouse.y)
                                    onClicked: {
                                        root.keyboardHighlightIndex = -1;
                                        root.tabChangeRequested(childDelegate.modelData.tabIndex);
                                        Qt.callLater(searchField.forceActiveFocus);
                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: root.navigationStateDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Anims.expressiveEffects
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
