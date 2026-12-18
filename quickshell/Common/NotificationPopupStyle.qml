pragma ComponentBehavior: Bound

import QtQuick

QtObject {
    id: profile

    required property bool critical
    required property var store
    readonly property var overrides: critical ? store.criticalValues : store.values
    readonly property var values: critical ? Object.assign({}, store.values, overrides) : overrides

    function set(key, value) {
        store.set(key, value, critical);
    }

    readonly property bool compact: SettingsData.notificationCompactMode
    readonly property real verticalPadding: values.padding ?? (compact ? Theme.notificationCardPaddingCompact : Theme.notificationCardPadding)
    readonly property real horizontalPadding: values.padding ?? Theme.spacingL
    readonly property real iconSize: values.iconSize ?? (compact ? Theme.notificationIconSizeCompact : Theme.notificationIconSizeNormal)
    readonly property real spacing: compact ? Theme.spacingXS : Theme.spacingS
    readonly property real buttonHeight: values.buttonHeight ?? (compact ? 20 : 24)
    readonly property real buttonSpacing: values.buttonSpacing ?? spacing
    readonly property real buttonPadding: values.buttonPadding ?? Theme.spacingM / 2
    readonly property real buttonRadius: values.buttonRadius ?? Theme.notificationButtonCornerRadius
    readonly property real radius: values.radius ?? Theme.cornerRadius
    readonly property real bodySize: values.bodySize || SettingsData.notificationBodyFontSize || Theme.fontSizeSmall
    readonly property real summarySize: values.summarySize || SettingsData.notificationSummaryFontSize || Theme.fontSizeMedium
    readonly property real bodyHeight: bodySize * 1.2 * (compact ? 1 : 2)
    readonly property real headerHeight: ((showApp || showTime ? Theme.fontSizeSmall : 0) + summarySize) * 1.2
    readonly property real collapsedHeight: Math.max(iconSize, closeSize, headerHeight + bodyHeight) + 8
    readonly property real privateHeight: Math.max(iconSize, closeSize, headerHeight) + 8
    // The original popup allocation includes the inset on both sides.
    readonly property real inset: 4
    readonly property real bottomPadding: showActions ? (values.padding ?? Math.max(0, verticalPadding - inset * 2)) : verticalPadding
    readonly property real baseHeight: surfaceHeight(collapsedHeight) + inset * 2

    function surfaceHeight(contentHeight) {
        const actionsHeight = showActions ? spacing + buttonHeight : 0;
        return verticalPadding + contentHeight + actionsHeight + bottomPadding + progressGap;
    }

    // Retained cards have no timeout bar, and history has no application actions.
    function centerHeight(withActions, measuredHeight = collapsedHeight) {
        const actions = withActions && showActions;
        const rowHeight = Math.max(actions ? collapsedHeight : 0, measuredHeight, iconSize, closeSize);
        const height = verticalPadding + rowHeight + (actions ? spacing + buttonHeight + bottomPadding : verticalPadding);
        return Math.max(height, (values.minimumHeight ?? 0) - inset * 2);
    }

    function automaticWidth(screenWidth) {
        return screenWidth ? Math.min(400, Math.max(320, screenWidth * 0.23)) : 380;
    }

    function widthFor(screenWidth) {
        return Math.min(values.popupWidth ?? automaticWidth(screenWidth), screenWidth || 640);
    }

    function resolve(key, fallback) {
        const choice = values[key];
        if (choice === "primary" || choice === "secondary")
            return Theme[choice];
        return choice ?? fallback;
    }

    readonly property bool showActions: values.showActions ?? true
    readonly property bool showApp: values.showApp ?? true
    readonly property bool showTime: values.showTime ?? true
    readonly property bool showProgress: values.showProgress ?? SettingsData.notificationShowTimeoutBar
    readonly property real progressHeight: values.progressHeight ?? 3
    readonly property real progressGap: showProgress ? Math.max(0, progressHeight + (values.progressOffset ?? 0) - (values.progressTop ? verticalPadding : bottomPadding)) : 0
    readonly property real topGap: values.progressTop ? progressGap : 0
    readonly property real bottomGap: values.progressTop ? 0 : progressGap
    readonly property real closeSize: values.closeSize ?? (compact ? 20 : 24)
    readonly property real headerReserve: Math.max(Theme.notificationHoverRevealMargin, closeSize)
    readonly property real iconRadius: values.iconRadius ?? iconSize / 2
    readonly property color iconBackground: (values.iconBackgroundEnabled ?? true) ? resolve("iconBackground", Theme.primaryHover) : "transparent"
    readonly property color accentColor: resolve("accentColor", Theme.primary)
    readonly property real accentWidth: critical ? (values.accentWidth ?? 7) : 0
    readonly property real hoverScale: (values.hoverScale ?? 101) / 100

    function stateColor(key, hoverKey, hovered, fallback) {
        const base = resolve(key, fallback);
        return hovered ? resolve(hoverKey, base) : base;
    }

    function outlineWidth(hovered, fallback) {
        const base = values.borderWidth ?? fallback;
        return hovered ? (values.hoverBorderWidth ?? base) : base;
    }
}
