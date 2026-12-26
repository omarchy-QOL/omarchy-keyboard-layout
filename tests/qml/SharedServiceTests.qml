import QtQuick
import Quickshell
import QtTest

// Loads the service the way Omarchy does, apart from whoever asks for it and
// from outside the shell's own folder. The whole widget needs a compositor.
TestCase {
    id: tests
    name: "SharedService"
    property var service: null
    property var asking: null
    readonly property string plugin: "file://" + Quickshell.env("TEST_PLUGIN")

    onCompletedChanged: if (completed)
        console.log("KEYBOARD_QML_RESULT", JSON.stringify({
            passed: qtest_results.passCount,
            failed: qtest_results.failCount
        }))

    function startService() {
        const component = Qt.createComponent(tests.plugin + "/Service.qml");
        compare(component.status, Component.Ready, component.errorString());
        return component.createObject(null);
    }

    function init() {
        tests.asking = Qt.createQmlObject(`
            import QtQuick
            import "${tests.plugin}/lib/service"
            QtObject { readonly property var service: SharedService.instance }`, tests);
        verify(tests.asking.service === null);
        tests.service = startService();
    }

    function cleanup() {
        tests.service.destroy();
        tryVerify(() => tests.asking.service === null);
        tests.asking.destroy();
    }

    function test_theRunningServiceIsFound() {
        verify(tests.asking.service === tests.service);
        tryVerify(() => tests.asking.service.supportKnown);
        verify(tests.asking.service.supported);
    }

    function test_aReloadedServiceTakesOver() {
        const old = tests.service;
        tests.service = startService();
        verify(tests.asking.service === tests.service);
        old.destroy();
        wait(50);
        verify(tests.asking.service === tests.service);
    }
}
