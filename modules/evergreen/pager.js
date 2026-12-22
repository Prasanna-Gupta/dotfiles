// Replace org.kde.plasma.pager in the top bar with Kara, at the same position.
// The old one is removed only after the new one exists.
var bars = panels();
for (var i = 0; i < bars.length; i++) {
    if (bars[i].location != "top") { continue; }
    var pager = bars[i].widgets("org.kde.plasma.pager")[0];
    var dots = bars[i].widgets("org.dhruv8sh.kara")[0];
    if (!dots) {
        dots = bars[i].addWidget("org.dhruv8sh.kara");
        if (dots && pager) { dots.index = pager.index; }
    }
    if (!dots) { print("Kara could not be added"); continue; }
    var set = {
        general: { type: 0, highlightType: 0, spacing: 9, animationDuration: 150 },
        type1: { t1width: 9, t1height: 9, t1activeWidth: 9, t1activeHeight: 9, t1radius: 5 },
        appearance: { defaultAltTextColors: false },
        mouseActions: { tooltipOnHover: true }
    };
    for (var group in set) {
        dots.currentConfigGroup = [group];
        for (var key in set[group]) { dots.writeConfig(key, set[group][key]); }
    }
    dots.reloadConfig();
    if (pager) { pager.remove(); }
}
