// Replace the stock pager in the top bar with Desktop Dots, at the same position.
// The old one is removed only after the new one exists.
panels().forEach(function (bar) {
    if (bar.location != "top") { return; }
    var pager = bar.widgets("org.kde.plasma.pager")[0];
    if (!pager || bar.widgets("com.prasanna.desktopdots").length) { return; }
    var dots = bar.addWidget("com.prasanna.desktopdots");
    if (!dots) { print("Desktop Dots could not be added"); return; }
    dots.index = pager.index;
    pager.remove();
});
