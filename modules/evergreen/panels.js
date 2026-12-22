// Night forest: slim floating bar on top, floating dock on the left.
//   bar:  [launcher] [desktops]      [clock]      [tray] [power]
//   dock: [pinned + running apps], hides when a window touches it
var old = panels();

// Dock pins: keep the ones already in use, else a default set.
// writeConfig needs a real list: a comma-joined string shows as one "?" icon.
function dockPins() {
    for (var i = 0; i < old.length; i++) {
        var tasks = old[i].widgets("org.kde.plasma.icontasks");
        for (var j = 0; j < tasks.length; j++) {
            tasks[j].currentConfigGroup = ["General"];
            var pins = String(tasks[j].readConfig("launchers", "")).split(",").filter(Boolean);
            if (pins.length) { return pins; }
        }
    }
    var pins = ["applications:kitty.desktop", "preferred://filemanager", "preferred://browser"];
    var editors = ["com.microsoft.VSCode.desktop", "code.desktop", "code-oss.desktop"];
    for (var k = 0; k < editors.length; k++) {
        if (applicationExists(editors[k])) { pins.push("applications:" + editors[k]); break; }
    }
    return pins;
}
var pins = dockPins();

function add(panel, type, group, config) {
    var w = panel.addWidget(type);
    if (config) {
        w.currentConfigGroup = [group];
        for (var key in config) { w.writeConfig(key, config[key]); }
    }
    return w;
}

var bar = new Panel;
bar.location = "top";
bar.alignment = "center";
bar.height = 2 * Math.round(gridUnit * 0.95);
bar.floating = true;
bar.opacity = "opaque";
var width = Math.round(screenGeometry(bar.screen).width * 0.82);
bar.lengthMode = "custom";
bar.minimumLength = width;
bar.maximumLength = width;

add(bar, "org.kde.plasma.icon", "General", {
    url: "file://" + userDataPath("data") + "/applications/prasanna-launcher.desktop"
});
// Desktop Dots (pager.sh installs it), else the stock pager
if (knownWidgetTypes.indexOf("com.prasanna.desktopdots") >= 0) {
    add(bar, "com.prasanna.desktopdots");
} else {
    add(bar, "org.kde.plasma.pager", "General", { showWindowOutlines: false });
}
add(bar, "org.kde.plasma.panelspacer");
add(bar, "org.kde.plasma.digitalclock", "Appearance", {
    dateFormat: "custom",
    customDateFormat: "ddd d MMM",
    dateDisplayFormat: 1        // beside the time
});
add(bar, "org.kde.plasma.panelspacer");
add(bar, "org.kde.plasma.systemtray");
add(bar, "org.kde.plasma.lock_logout", "General", {
    show_lockScreen: false, show_requestLogoutScreen: true
});

var dock = new Panel;
dock.location = "left";
dock.alignment = "center";
dock.height = 2 * Math.round(gridUnit * 1.9);
dock.floating = true;
dock.opacity = "opaque";
dock.lengthMode = "fit";
dock.hiding = "dodgewindows";
add(dock, "org.kde.plasma.icontasks", "General", {
    launchers: pins
});

// Remove the previous panels only after the new ones exist
for (var i = 0; i < old.length; i++) { old[i].remove(); }
