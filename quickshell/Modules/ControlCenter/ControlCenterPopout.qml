import QtQuick
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Widgets
import "./utils/layout.js" as LayoutUtils
import "./utils/state.js" as StateUtils

DankPopout {
    id: root

    layerNamespace: "dms:control-center"
    fullHeightSurface: true

    property string expandedSection: ""
    property var triggerScreen: null
    property bool editMode: false
    property int expandedWidgetIndex: -1
    property var expandedWidgetData: null
    property bool powerMenuOpen: powerMenuModalLoader?.item?.shouldBeVisible ?? false
    property real targetPopupHeight: 400
    property bool _heightUpdatePending: false

    signal lockRequested

    property bool settingsOpen: false
    readonly property var options: SettingsData.centerProfiles.options
    readonly property bool drawerOnLeft: triggerX + triggerWidth / 2 > (triggerScreen?.width ?? 1366) / 2
    // The trigger coordinate already includes the opening bar and its gaps.
    readonly property real edgeInset: Math.max(Theme.spacingL, storedBarConfig?.popupGapsAuto === false
        ? (storedBarConfig.popupGapsManual ?? 4) : storedBarSpacing)
    readonly property real availableWidth: {
        const width = triggerScreen?.width ?? 1366;
        const left = effectiveBarPosition === SettingsData.Position.Left ? triggerX : 0;
        const right = effectiveBarPosition === SettingsData.Position.Right ? width - triggerX : 0;
        return Math.max(0, width - Math.max(edgeInset, adjacentBarInfo.leftBar, left)
            - Math.max(edgeInset, adjacentBarInfo.rightBar, right));
    }
    readonly property real availableHeight: {
        const height = triggerScreen?.height ?? 1080;
        const top = effectiveBarPosition === SettingsData.Position.Top ? triggerY : 0;
        const bottom = effectiveBarPosition === SettingsData.Position.Bottom ? height - triggerY : 0;
        return Math.max(0, height - Math.max(edgeInset, adjacentBarInfo.topBar, top)
            - Math.max(edgeInset, adjacentBarInfo.bottomBar, bottom));
    }
    readonly property int defaultMinHeight: 300
    readonly property real maxContentHeight: Math.min(availableHeight, options.maxHeight)
    readonly property var panelGeometry: LayoutUtils.panelGeometry(availableWidth,
        columnPreview || SettingsData.controlCenterColumns, options, settingsOpen)
    surfaceBlurAllowed: Theme.ccBlurAllowed
    surfaceShadowAllowed: !Theme.ccNoBackground && Theme.ccStyle?.shadow !== false
    surfaceRadiusOverride: Theme.ccStyle?.outerRadius ?? null
    surfaceBorderOverride: Theme.ccCustomBorder ? {width: Theme.ccBorderWidth, color: Theme.ccBorderColor} : null
    surfaceColorOverride: Theme.ccNoBackground || Theme.ccStyle?.opacity !== undefined || (Theme.ccStyle?.background ?? "auto") !== "auto"
        ? Theme.controlCenterSurface(useConnectedBackend && Theme.isConnectedEffect ? Theme.connectedSurfaceColor : Theme.readableSurface) : null
    onOptionsChanged: queueTargetPopupHeightUpdate()
    onAvailableHeightChanged: queueTargetPopupHeightUpdate()

    function updateTargetPopupHeight() {
        const target = LayoutUtils.panelHeight(availableHeight, contentLoader.item?.targetImplicitHeight ?? 400, options, defaultMinHeight);
        if (Math.abs(targetPopupHeight - target) < 0.5)
            return;
        targetPopupHeight = target;
    }

    function queueTargetPopupHeightUpdate() {
        if (_heightUpdatePending)
            return;
        _heightUpdatePending = true;
        Qt.callLater(() => {
            _heightUpdatePending = false;
            updateTargetPopupHeight();
        });
    }

    function collapseAll() {
        expandedSection = "";
        expandedWidgetIndex = -1;
        expandedWidgetData = null;
        queueTargetPopupHeightUpdate();
    }

    onEditModeChanged: {
        if (editMode)
            collapseAll();
        queueTargetPopupHeightUpdate();
    }

    onVisibleChanged: {
        if (!visible) {
            collapseAll();
        }
    }

    // Defer open one tick so screen-change geometry settles before the surface
    // maps; a synchronous open churns the surface and loses the blur on a switch.
    function present() {
        Qt.callLater(open);
    }

    function openWithSection(section) {
        StateUtils.openWithSection(root, section);
    }

    function toggleSection(section) {
        StateUtils.toggleSection(root, section);
    }

    property real columnPreview: 0
    popupWidth: panelGeometry.total
    popupHeight: targetPopupHeight
    triggerWidth: 80
    positioning: ""
    screen: triggerScreen

    property bool credentialsPromptOpen: NetworkService.credentialsRequested
    property bool wifiPasswordModalOpen: PopoutService.wifiPasswordModal?.shouldBeVisible ?? false
    property bool polkitModalOpen: PopoutService.polkitAuthModal?.visible ?? false
    property bool anyModalOpen: credentialsPromptOpen || wifiPasswordModalOpen || polkitModalOpen || powerMenuOpen

    backgroundInteractive: !anyModalOpen
    hoverDismissSuspended: editMode || anyModalOpen

    onCredentialsPromptOpenChanged: {
        if (credentialsPromptOpen && shouldBeVisible)
            close();
    }

    onPolkitModalOpenChanged: {
        if (polkitModalOpen && shouldBeVisible)
            close();
    }

    customKeyboardFocus: anyModalOpen ? WlrKeyboardFocus.None : null

    onBackgroundClicked: close()

    onShouldBeVisibleChanged: {
        if (shouldBeVisible) {
            queueTargetPopupHeightUpdate();
            Qt.callLater(() => {
                if (shouldBeVisible && NetworkService.activeService)
                    NetworkService.activeService.autoRefreshEnabled = NetworkService.wifiEnabled;
            });
        } else {
            collapseAll();
            editMode = false;
            Qt.callLater(() => {
                if (shouldBeVisible)
                    return;
                if (NetworkService.activeService) {
                    NetworkService.activeService.autoRefreshEnabled = false;
                }
                if (BluetoothService.adapter && BluetoothService.adapter.discovering)
                    BluetoothService.adapter.discovering = false;
            });
        }
    }

    onExpandedSectionChanged: queueTargetPopupHeightUpdate()
    onExpandedWidgetIndexChanged: queueTargetPopupHeightUpdate()
    onTriggerScreenChanged: queueTargetPopupHeightUpdate()

    Connections {
        target: contentLoader
        function onLoaded() {
            root.queueTargetPopupHeightUpdate();
        }
    }

    Connections {
        target: contentLoader.item
        ignoreUnknownSignals: true
        function onTargetImplicitHeightChanged() {
            root.queueTargetPopupHeightUpdate();
        }
        function onImplicitHeightChanged() {
            root.queueTargetPopupHeightUpdate();
        }
    }

    content: Component {
        ControlCenterPanel {
            host: root
        }
    }

    property var colorPickerModal: null
    property var powerMenuModalLoader: null
}
