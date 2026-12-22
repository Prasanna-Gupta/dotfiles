// Night forest: slim floating bar on top, floating dock on the left.
//   bar:  [launcher] [desktops]      [clock]      [tray] [power]
//   dock: [pinned + running apps], hides when a window touches it
var old = panels();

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
add(bar, "org.kde.plasma.pager", "General", { showWindowOutlines: false });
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
dock.height = 2 * Math.round(gridUnit * 1.6);
dock.floating = true;
dock.opacity = "opaque";
dock.lengthMode = "fit";
dock.hiding = "dodgewindows";
add(dock, "org.kde.plasma.icontasks", "General", {
    launchers: [
        "applications:kitty.desktop",
        "preferred://filemanager",
        "preferred://browser",
        "applications:code.desktop"
    ].join(",")
});

// Remove the previous panels only after the new ones exist
for (var i = 0; i < old.length; i++) { old[i].remove(); }
