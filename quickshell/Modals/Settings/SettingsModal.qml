import QtQuick
import Quickshell
import qs.Common
import qs.Modals.FileBrowser
import qs.Services
import qs.Widgets

DankFloatingWindow {
    id: settingsModal

    property var profileBrowser: profileBrowserLoader.item
    property var wallpaperBrowser: wallpaperBrowserLoader.item

    Component.onCompleted: MultimediaService.ensureProbed()

    function openProfileBrowser(allowStacking) {
        profileBrowserLoader.active = true;
        if (!profileBrowserLoader.item)
            return;
        if (allowStacking !== undefined)
            profileBrowserLoader.item.allowStacking = allowStacking;
        profileBrowserLoader.item.open();
    }

    function openWallpaperBrowser(allowStacking) {
        wallpaperBrowserLoader.active = true;
        if (!wallpaperBrowserLoader.item)
            return;
        if (allowStacking !== undefined)
            wallpaperBrowserLoader.item.allowStacking = allowStacking;
        wallpaperBrowserLoader.item.open();
    }
    property alias sidebar: sidebar
    property int currentTabIndex: 0
    property string displaySubPage: ""
    property string topBarSubPage: ""
    property string appearanceSubPage: ""
    property string generalSubPage: ""

    property bool shouldHaveFocus: visible
    property bool allowFocusOverride: false
    property alias shouldBeVisible: settingsModal.visible
    property bool isCompactMode: width < 700
    property bool menuVisible: !isCompactMode
    property bool enableAnimations: true
    property string keybindSearchQuery: ""

    readonly property bool isDisplayHubActive: currentTabIndex === 53 && displaySubPage === ""
    readonly property var displaySubPages: ({
        "display_config": { tabIndex: 24, title: I18n.tr("Configuration") },
        "display_gamma": { tabIndex: 25, title: I18n.tr("Gamma Control") },
        "display_widgets": { tabIndex: 26, title: I18n.tr("Display Widgets") }
    })

    readonly property bool isTopBarHubActive: currentTabIndex === 54 && topBarSubPage === ""
    readonly property var topBarSubPages: ({
        "topbar_appearance": { tabIndex: 6, title: I18n.tr("Appearance") },
        "topbar_settings": { tabIndex: 3, title: I18n.tr("General") },
        "topbar_widgets": { tabIndex: 22, title: I18n.tr("Widgets") },
        "workspaces": { tabIndex: 4, title: I18n.tr("Workspaces") },
        "frame": { tabIndex: 33, title: I18n.tr("Frame") },
        "dank_island": { tabIndex: 46, title: I18n.tr("Island") },
        "dashboard": { tabIndex: 43, title: I18n.tr("Dashboard") }
    })

    readonly property bool isAppearanceHubActive: currentTabIndex === 55 && appearanceSubPage === ""
    readonly property var appearanceSubPages: ({
        "appearance_time_weather": { tabIndex: 1, title: I18n.tr("Time & Weather") },
        "appearance_theme": { tabIndex: 10, title: I18n.tr("Theme & Colors") },
        "appearance_typography": { tabIndex: 14, title: I18n.tr("Typography & Motion") },
        "appearance_sounds": { tabIndex: 15, title: I18n.tr("Sounds") },
        "appearance_compositor_layout": { tabIndex: 37, title: I18n.tr("Compositor Layout") },
        "settings_window": { tabIndex: 67, title: I18n.tr("Settings Interface") },
        "settings_interface_cards": { tabIndex: 67, title: I18n.tr("Cards") },
        "settings_interface_buttons": { tabIndex: 67, title: I18n.tr("Buttons") },
        "settings_interface_sidebar": { tabIndex: 67, title: I18n.tr("Sidebar") }
    })

    readonly property bool isGeneralHubActive: currentTabIndex === 56 && generalSubPage === ""
    readonly property var generalSubPages: ({
        "general_default_apps": { tabIndex: 34, title: I18n.tr("Default Apps") },
        "general_running_apps": { tabIndex: 19, title: I18n.tr("Running Apps") },
        "general_window_rules": { tabIndex: 38, title: I18n.tr("Window Rules") },
        "general_locale": { tabIndex: 30, title: I18n.tr("Locale") },
        "general_updater": { tabIndex: 20, title: I18n.tr("System Updater") },
        "general_plugins": { tabIndex: 12, title: I18n.tr("Plugins") },
        "general_about": { tabIndex: 13, title: I18n.tr("About") },
        "general_multiplexers": { tabIndex: 32, title: I18n.tr("Multiplexers") }
    })

    signal closingModal

    function show() {
        if (visible && !backingWindowVisible) {
            visible = false;
        }
        CompositorService.closeNiriOverviewOnWindowFocus();
        visible = true;
    }

    function hide() {
        visible = false;
    }

    function toggle() {
        if (visible && backingWindowVisible) {
            hide();
            return;
        }
        show();
    }

    function openDisplaySubPage(pageId: string) {
        if (!displaySubPages[pageId])
            return;
        displaySubPage = pageId;
        topBarSubPage = "";
        currentTabIndex = displaySubPages[pageId].tabIndex;
    }

    function goBackDisplayHub() {
        displaySubPage = "";
        currentTabIndex = 53;
    }

    function isDisplaySubTab(tabIndex: int): bool {
        for (var key in displaySubPages) {
            if (displaySubPages[key].tabIndex === tabIndex)
                return true;
        }
        return false;
    }

    function openTopBarSubPage(pageId: string) {
        if (!topBarSubPages[pageId])
            return;
        topBarSubPage = pageId;
        displaySubPage = "";
        currentTabIndex = topBarSubPages[pageId].tabIndex;
    }

    function goBackTopBarHub() {
        topBarSubPage = "";
        currentTabIndex = 54;
    }

    function isTopBarSubTab(tabIndex: int): bool {
        for (var key in topBarSubPages) {
            if (topBarSubPages[key].tabIndex === tabIndex)
                return true;
        }
        return false;
    }

    function openAppearanceSubPage(pageId: string) {
        if (!appearanceSubPages[pageId])
            return;
        appearanceSubPage = pageId;
        displaySubPage = "";
        topBarSubPage = "";
        generalSubPage = "";
        currentTabIndex = appearanceSubPages[pageId].tabIndex;
    }

    function goBackAppearanceHub() {
        appearanceSubPage = "";
        currentTabIndex = 55;
    }

    function isAppearanceSubTab(tabIndex: int): bool {
        for (var key in appearanceSubPages) {
            if (appearanceSubPages[key].tabIndex === tabIndex)
                return true;
        }
        return false;
    }

    function openSettingsWindowSubPage(pageId: string) {
        if (!appearanceSubPages[pageId])
            return;
        appearanceSubPage = pageId;
        displaySubPage = "";
        topBarSubPage = "";
        generalSubPage = "";
        currentTabIndex = appearanceSubPages[pageId].tabIndex;
    }

    function goBackSettingsWindowHub() {
        appearanceSubPage = "";
        currentTabIndex = 55;
    }

    function isSettingsWindowSubTab(tabIndex: int): bool {
        return tabIndex === 67;
    }

    function goBackSettingsInterfaceHub() {
        appearanceSubPage = "settings_window";
        currentTabIndex = 67;
    }

    function openGeneralSubPage(pageId: string) {
        if (!generalSubPages[pageId])
            return;
        generalSubPage = pageId;
        displaySubPage = "";
        topBarSubPage = "";
        appearanceSubPage = "";
        currentTabIndex = generalSubPages[pageId].tabIndex;
    }

    function goBackGeneralHub() {
        generalSubPage = "";
        currentTabIndex = 56;
    }

    function isGeneralSubTab(tabIndex: int): bool {
        for (var key in generalSubPages) {
            if (generalSubPages[key].tabIndex === tabIndex)
                return true;
        }
        return false;
    }

    function setTabIndex(tabIndex: int) {
        if (tabIndex < 0)
            return;

        if (tabIndex === 53) {
            displaySubPage = "";
            topBarSubPage = "";
            appearanceSubPage = "";
            generalSubPage = "";
        } else if (isDisplaySubTab(tabIndex)) {
            topBarSubPage = "";
            appearanceSubPage = "";
            generalSubPage = "";
            for (var dKey in displaySubPages) {
                if (displaySubPages[dKey].tabIndex === tabIndex) {
                    displaySubPage = dKey;
                    break;
                }
            }
        } else if (tabIndex === 54) {
            topBarSubPage = "";
            displaySubPage = "";
            appearanceSubPage = "";
            generalSubPage = "";
        } else if (isTopBarSubTab(tabIndex)) {
            displaySubPage = "";
            appearanceSubPage = "";
            generalSubPage = "";
            for (var tKey in topBarSubPages) {
                if (topBarSubPages[tKey].tabIndex === tabIndex) {
                    topBarSubPage = tKey;
                    break;
                }
            }
        } else if (tabIndex === 55) {
            appearanceSubPage = "";
            displaySubPage = "";
            topBarSubPage = "";
            generalSubPage = "";
        } else if (isAppearanceSubTab(tabIndex)) {
            displaySubPage = "";
            topBarSubPage = "";
            generalSubPage = "";
            // tabIndex 67 é compartilhado por Settings Interface Hub e suas
            // subpáginas (Cards, Buttons, Sidebar). A entrada pela Sidebar
            // deve sempre abrir o hub, nunca uma subpágina. Não depender da
            // ordem de iteração de appearanceSubPages para resolver índices
            // compartilhados.
            appearanceSubPage = "settings_window";
        } else if (tabIndex === 56) {
            generalSubPage = "";
            displaySubPage = "";
            topBarSubPage = "";
            appearanceSubPage = "";
        } else if (isGeneralSubTab(tabIndex)) {
            displaySubPage = "";
            topBarSubPage = "";
            appearanceSubPage = "";
            for (var gKey in generalSubPages) {
                if (generalSubPages[gKey].tabIndex === tabIndex) {
                    generalSubPage = gKey;
                    break;
                }
            }
        } else {
            displaySubPage = "";
            topBarSubPage = "";
            appearanceSubPage = "";
            generalSubPage = "";
        }

        currentTabIndex = tabIndex;
        sidebar.autoExpandForTab(tabIndex);
    }

    function showWithTab(tabIndex: int) {
        setTabIndex(tabIndex);
        show();
    }

    function showWithTabName(tabName: string) {
        setTabIndex(sidebar.resolveTabIndex(tabName));
        show();
    }

    function resolveTabIndex(tabName: string): int {
        return sidebar.resolveTabIndex(tabName);
    }

    function showKeybindsSearch(query: string) {
        keybindSearchQuery = query || "";
        showWithTabName("keybinds");
    }

    function openPluginSettings(pluginId: string) {
        setTabIndex(12);
        content.openPluginSettings(pluginId);
    }

    function toggleMenu() {
        enableAnimations = true;
        menuVisible = !menuVisible;
    }

    objectName: "settingsModal"
    title: I18n.tr("Settings", "settings window title")
    minimumSize: Qt.size(500, 400)
    implicitWidth: 900
    implicitHeight: screen ? Math.min(940, screen.height - 100) : 940
    visible: false

    onClosed: hide()

    onIsCompactModeChanged: {
        enableAnimations = false;
        if (!isCompactMode) {
            menuVisible = true;
        }
        Qt.callLater(() => {
            enableAnimations = true;
        });
    }

    onVisibleChanged: {
        if (!visible) {
            displaySubPage = "";
            topBarSubPage = "";
            appearanceSubPage = "";
            generalSubPage = "";
            closingModal();
        } else {
            Qt.callLater(() => {
                sidebar.focusSearch();
            });
        }
    }

    Loader {
        active: settingsModal.visible
        sourceComponent: Component {
            Ref {
                service: CupsService
            }
        }
    }

    LazyLoader {
        id: profileBrowserLoader
        active: false

        FileBrowserModal {
            id: profileBrowserItem

            allowStacking: true
            parentModal: settingsModal
            browserTitle: I18n.tr("Select Profile Image", "profile image file browser title")
            browserIcon: "person"
            browserType: "profile"
            showHiddenFiles: true
            fileExtensions: ["*.jpg", "*.jpeg", "*.png", "*.bmp", "*.gif", "*.webp", "*.jxl", "*.avif", "*.heif", "*.exr"]
            onFileSelected: path => {
                PortalService.setProfileImage(path);
                close();
            }
            onDialogClosed: () => {
                allowStacking = true;
                Qt.callLater(() => profileBrowserLoader.active = false);
            }
        }
    }

    LazyLoader {
        id: wallpaperBrowserLoader
        active: false

        FileBrowserModal {
            id: wallpaperBrowserItem

            allowStacking: true
            parentModal: settingsModal
            browserTitle: I18n.tr("Select Wallpaper", "wallpaper file browser title")
            browserIcon: "wallpaper"
            browserType: "wallpaper"
            showHiddenFiles: true
            fileExtensions: ["*.jpg", "*.jpeg", "*.png", "*.bmp", "*.gif", "*.webp", "*.jxl", "*.avif", "*.heif", "*.exr"]
            onFileSelected: path => {
                SessionData.setWallpaper(path);
                // Do NOT clear wallpaperCyclingFolderPath when selecting a specific wallpaper image
                SessionData.saveSettings();
                close();
            }
            onDialogClosed: () => {
                allowStacking = true;
                Qt.callLater(() => wallpaperBrowserLoader.active = false);
            }
        }
    }

    FocusScope {
        id: contentFocusScope

        LayoutMirroring.enabled: I18n.isRtl
        LayoutMirroring.childrenInherit: true

        anchors.fill: parent
        focus: true

        Column {
            anchors.fill: parent
            spacing: 0

            Item {
                width: parent.width
                height: 48
                z: 10

                MouseArea {
                    anchors.fill: parent
                    onPressed: windowControls.tryStartMove()
                    onDoubleClicked: windowControls.tryToggleMaximize()
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacingL
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingM

                    DankActionButton {
                        visible: settingsModal.isCompactMode
                        circular: false
                        iconName: "menu"
                        iconSize: Theme.iconSize - 4
                        iconColor: Theme.surfaceText
                        abBgColor: SettingsData.settingsButtonBgColor
                        abIconColor: SettingsData.settingsButtonIconColor
                        abSizeOverride: SettingsData.settingsButtonHeight
                        abRadiusOverride: SettingsData.settingsButtonRadius
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: () => {
                            settingsModal.toggleMenu();
                        }
                    }

                    DankIcon {
                        name: "settings"
                        size: Theme.iconSize
                        color: Theme.primary
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    StyledText {
                        text: I18n.tr("Settings")
                        font.pixelSize: Theme.fontSizeXLarge
                        color: Theme.surfaceText
                        font.weight: Font.Medium
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spacingM
                    anchors.top: parent.top
                    anchors.topMargin: Theme.spacingM
                    spacing: Theme.spacingXS

                    DankActionButton {
                        visible: windowControls.canMaximize && SettingsData.settingsShowMaximizeButton
                        circular: false
                        iconName: settingsModal.maximized ? "fullscreen_exit" : "fullscreen"
                        iconSize: Theme.iconSize - 4
                        iconColor: Theme.surfaceText
                        abBgColor: SettingsData.settingsButtonBgColor
                        abIconColor: SettingsData.settingsButtonIconColor
                        abSizeOverride: SettingsData.settingsButtonHeight
                        abRadiusOverride: SettingsData.settingsButtonRadius
                        onClicked: windowControls.tryToggleMaximize()
                    }

                    DankActionButton {
                        circular: false
                        iconName: "close"
                        iconSize: Theme.iconSize - 4
                        iconColor: Theme.surfaceText
                        abBgColor: SettingsData.settingsButtonBgColor
                        abIconColor: SettingsData.settingsButtonIconColor
                        abSizeOverride: SettingsData.settingsButtonHeight
                        abRadiusOverride: SettingsData.settingsButtonRadius
                        onClicked: settingsModal.hide()
                    }
                }
            }

            Rectangle {
                id: readOnlyBanner

                property bool showBanner: (SettingsData._isReadOnly && SettingsData._hasUnsavedChanges) || (SessionData._isReadOnly && SessionData._hasUnsavedChanges)

                width: parent.width
                height: showBanner ? bannerContent.implicitHeight + Theme.spacingM * 2 : 0
                color: Theme.floatingWindowNestedSurface
                visible: showBanner
                clip: true

                Behavior on height {
                    NumberAnimation {
                        duration: Theme.shortDuration
                        easing.type: Theme.standardEasing
                    }
                }

                Row {
                    id: bannerContent

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.spacingL
                    anchors.rightMargin: Theme.spacingM
                    spacing: Theme.spacingM

                    DankIcon {
                        name: "info"
                        size: Theme.iconSize
                        color: Theme.warning
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    StyledText {
                        id: bannerText

                        text: I18n.tr("Settings are read-only. Changes will not persist.", "read-only settings warning for NixOS home-manager users")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceText
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(100, parent.width - (copySettingsButton.visible ? copySettingsButton.width + Theme.spacingM : 0) - (copySessionButton.visible ? copySessionButton.width + Theme.spacingM : 0) - Theme.spacingM * 2 - Theme.iconSize)
                        wrapMode: Text.WordWrap
                    }

                    DankButton {
                        id: copySettingsButton

                        visible: SettingsData._isReadOnly && SettingsData._hasUnsavedChanges
                        text: "settings.json"
                        iconName: "content_copy"
                        backgroundColor: Theme.primary
                        textColor: Theme.primaryText
                        buttonHeight: 32
                        horizontalPadding: Theme.spacingM
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            Quickshell.execDetached(["dms", "cl", "copy", SettingsData.getCurrentSettingsJson()]);
                            ToastService.showInfo(I18n.tr("Copied to clipboard"));
                        }
                    }

                    DankButton {
                        id: copySessionButton

                        visible: SessionData._isReadOnly && SessionData._hasUnsavedChanges
                        text: "session.json"
                        iconName: "content_copy"
                        backgroundColor: Theme.primary
                        textColor: Theme.primaryText
                        buttonHeight: 32
                        horizontalPadding: Theme.spacingM
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            Quickshell.execDetached(["dms", "cl", "copy", SessionData.getCurrentSessionJson()]);
                            ToastService.showInfo(I18n.tr("Copied to clipboard"));
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: parent.height - 48 - readOnlyBanner.height
                clip: true

                SettingsSidebar {
                    id: sidebar

                    anchors.left: parent.left
                    width: settingsModal.isCompactMode ? parent.width : sidebar.implicitWidth
                    visible: settingsModal.isCompactMode ? settingsModal.menuVisible : true
                    parentModal: settingsModal
                    currentIndex: settingsModal.currentTabIndex
                    onTabChangeRequested: tabIndex => {
                        settingsModal.setTabIndex(tabIndex);
                        if (settingsModal.isCompactMode) {
                            settingsModal.enableAnimations = true;
                            settingsModal.menuVisible = false;
                        }
                    }
                }

                Item {
                    anchors.left: settingsModal.isCompactMode ? (settingsModal.menuVisible ? sidebar.right : parent.left) : sidebar.right
                    anchors.right: parent.right
                    height: parent.height
                    clip: true

                    SettingsContent {
                        id: content

                        anchors.fill: parent
                        parentModal: settingsModal
                        currentIndex: settingsModal.currentTabIndex
                    }
                }
            }
        }
    }

    FloatingWindowControls {
        id: windowControls
        targetWindow: settingsModal
    }
}
