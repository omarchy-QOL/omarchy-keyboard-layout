pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/service" as Shared

Item {
    id: root

    readonly property string pluginPath: Quickshell.env("HOME")
                                         + "/.config/omarchy/plugins/io.github.ilyazar.keyboard-layout"
    readonly property string helperPath: pluginPath + "/native/keyboard-layoutd"

    property bool trackingEnabled: false
    // layout for windows without a remembered one, -1 keeps the one in use
    property int newWindowLayout: -1
    // layout names for remembering the last layout per app, empty when off
    property string appLayoutKeys: ""
    property bool supportKnown: false
    property bool supported: false
    property bool appLayoutsSupported: false

    signal restoreRequested(int layout)

    function setTrackingEnabled(enabled) {
        root.trackingEnabled = enabled;
        root.syncTracker();
    }

    function setNewWindowLayout(layout, appLayoutKeys) {
        if (root.newWindowLayout === layout && root.appLayoutKeys === appLayoutKeys)
            return;
        root.newWindowLayout = layout;
        root.appLayoutKeys = appLayoutKeys;
        // The option is a command-line argument, so restart a running helper
        // to pick it up.
        if (layoutTracker.running)
            layoutTracker.running = false;
    }

    function trackerCommand() {
        var command = ["setpriv", "--pdeathsig", "TERM", root.helperPath];
        // an older helper without the option keeps the layout in use instead
        if (root.appLayoutKeys !== "" && root.appLayoutsSupported)
            command.push("--app-layouts", root.appLayoutKeys);
        else if (root.newWindowLayout >= 0)
            command.push("--new-window-layout", String(root.newWindowLayout));
        return command;
    }

    function syncTracker() {
        if (root.trackingEnabled && root.supported) {
            if (!layoutTracker.running)
                layoutTracker.running = true;
            return;
        }

        trackerRestartTimer.stop();
        if (layoutTracker.running)
            layoutTracker.running = false;
    }

    function updateSupport(raw) {
        let supported = false;
        let appLayouts = false;
        try {
            const capabilities = JSON.parse(raw);
            supported = capabilities.schemaVersion === 1 && capabilities.keymap === true && capabilities.tracking
                    === true;
            appLayouts = capabilities.appLayouts === true;
        } catch (error) {
            supported = false;
        }
        supportDeadline.stop();
        root.supportKnown = true;
        root.supported = supported;
        root.appLayoutsSupported = supported && appLayouts;
        root.syncTracker();
    }

    function parseRestore(line) {
        var match = String(line || "").trim().match(/^restore:([0-9]+)$/);
        if (match)
            root.restoreRequested(Number(match[1]));
    }

    Component.onCompleted: {
        Shared.SharedService.instance = root;
        supportDeadline.start();
        supportProcess.running = true;
    }
    Component.onDestruction: if (Shared.SharedService.instance === root)
        Shared.SharedService.instance = null

    Process {
        id: supportProcess
        command: [root.helperPath, "--probe"]
        clearEnvironment: true
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.updateSupport(text)
        }
        onExited: function (exitCode) {
            if (exitCode !== 0)
                root.updateSupport("");
        }
    }

    Timer {
        id: supportDeadline
        interval: 3000
        onTriggered: {
            supportProcess.signal(9);
            root.updateSupport("");
        }
    }

    Process {
        id: layoutTracker
        command: root.trackerCommand()
        stdout: SplitParser {
            onRead: function (line) {
                root?.parseRestore(line);
            }
        }
        onRunningChanged: {
            if (!running && root.trackingEnabled && root.supported)
                trackerRestartTimer.restart();
        }
    }

    Timer {
        id: trackerRestartTimer
        interval: 1000
        onTriggered: root.syncTracker()
    }
}
