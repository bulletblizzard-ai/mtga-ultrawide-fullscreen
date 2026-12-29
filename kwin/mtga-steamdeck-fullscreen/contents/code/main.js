function isArena(window) {
    if (!window || window.deleted || !window.normalWindow || window.transient) {
        return false;
    }

    var identifiers = [
        window.caption,
        window.resourceClass,
        window.resourceName,
        window.desktopFileName
    ];
    var arenaPattern = /^(?:mtga(?:\.exe)?|mtg\s*arena|magic:\s*the gathering arena|steam_app_2141910)$/i;

    return identifiers.some(function (identifier) {
        return arenaPattern.test(String(identifier || ""));
    });
}

function enforceFullscreen(window) {
    if (isArena(window) && window.fullScreenable && !window.fullScreen) {
        window.fullScreen = true;
    }
}

function watchWindow(window) {
    function restore() {
        enforceFullscreen(window);
    }

    // Proton can publish Arena's title and class after the window is added.
    window.captionChanged.connect(restore);
    window.windowClassChanged.connect(restore);
    window.desktopFileNameChanged.connect(restore);
    window.fullScreenChanged.connect(restore);
    window.frameGeometryChanged.connect(restore);
    restore();
}

workspace.stackingOrder.forEach(watchWindow);
workspace.windowAdded.connect(watchWindow);
workspace.windowActivated.connect(enforceFullscreen);
