.import qs.Common as Common
.import "../../../Common/settings/SettingsSpec.js" as Spec
.import "layout.js" as Layout

function getWidgetForId(definitions, id) {
    return definitions.find(w => w.id === id);
}

function addWidget(id) {
    const widgets = Common.SettingsData.controlCenterWidgets.slice();
    const multiple = ["diskUsage", "brightnessSlider", "quickTiles"].includes(id);
    if (!multiple && widgets.some(w => w.id === id))
        return;
    const widget = { id, enabled: true, width: 50 };
    if (multiple)
        widget.instanceId = Date.now().toString(36) + Math.random().toString(36).slice(2);
    if (id === "diskUsage")
        Object.assign(widget, { mountPath: "/", showMountPath: true });
    if (id === "brightnessSlider")
        widget.deviceName = "";
    if (id === "notificationCenter")
        Object.assign(widget, { width: 100, h: 5 });
    if (id === "mediaPlayer" || id === "userProfile")
        Object.assign(widget, Spec.SPEC.controlCenterWidgets.def.find(w => w.id === id));
    widgets.push(widget);
    Common.SettingsData.set("controlCenterWidgets", widgets);
}

function removeWidget(index) {
    const widgets = Common.SettingsData.controlCenterWidgets.slice();
    if (!widgets[index])
        return;
    const [removed] = widgets.splice(index, 1);
    if (removed.id === "quickTiles" && removed.instanceId) {
        widgets.forEach((w, i) => {
            if (w.group === removed.instanceId)
                widgets[i] = ungroup(w);
        });
    }
    Common.SettingsData.set("controlCenterWidgets", widgets);
}

function ungroup(widget) {
    const freed = Object.assign({}, widget);
    delete freed.group;
    delete freed.col;
    delete freed.row;
    return freed;
}

function moveToGroup(index, group, beforeIndex = -1) {
    const widgets = Common.SettingsData.controlCenterWidgets.slice();
    if (!widgets[index] || !Layout.canGroup(widgets[index].id) || index === beforeIndex)
        return;
    const before = widgets[beforeIndex];
    const widget = ungroup(widgets.splice(index, 1)[0]);
    if (group)
        widget.group = group;
    widgets.splice(before ? widgets.indexOf(before) : widgets.length, 0, widget);
    Common.SettingsData.set("controlCenterWidgets", widgets);
}

function resetToDefault() {
    Common.SettingsData.setControlCenterLayout(Spec.SPEC.controlCenterWidgets.def, Spec.SPEC.controlCenterColumns.def);
}

function clearAll() {
    Common.SettingsData.set("controlCenterWidgets", []);
}
