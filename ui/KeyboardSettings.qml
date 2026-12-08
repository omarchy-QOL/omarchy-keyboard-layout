pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons
import qs.Ui
import "../lib/PulseColor.js" as PulseColor

Column {
    id: root

    required property color foreground
    required property color urgent
    required property string fontFamily
    required property string pulseColor
    required property bool animationEnabled
    required property bool showSingleLayout
    property bool keycapStyle: false
    required property bool perWindowLayoutsActive
    required property int newWindowLayoutIndex
    property bool rememberAppLayouts: false
    required property bool trackerSupportKnown
    required property bool trackerSupported
    required property string shortcutLabel
    required property var layoutKeys
    required property var layoutLabels
    required property int maxLayoutLabelLength
    readonly property bool keyboardInputActive: colorDropdown.popupOpen || newWindowDropdown.popupOpen || layoutDropdown.popupOpen || layoutLabelEditor.activeFocus || (customColorEditorVisible && customColorField.activeFocus)
    readonly property int compactToggleHeight: Math.round(Style.font.caption * 1.2)
    property bool customColorEditorVisible: false
    property string selectedLayoutKey: ""
    // The current choice comes first, so opening the list does not move the
    // cursor away from it, then its own group, then the other group.
    readonly property var newWindowChoices: {
        const modes = [{
                label: "Current",
                key: "",
                tip: "New windows start with the layout you're using\nnow. After that, each window keeps its own."
            }, {
                label: "Per app",
                key: "last-used-by-app",
                tip: "New windows start with the layout you last picked\nin that app. This is remembered even after a restart."
            }];
        const layouts = root.layoutKeys.map(function (key) {
            return {
                label: key,
                key: key,
                tip: ""
            };
        });
        const selected = root.rememberAppLayouts ? "last-used-by-app" : (root.layoutKeys[root.newWindowLayoutIndex] || "");
        const groups = root.newWindowLayoutIndex >= 0 && !root.rememberAppLayouts ? layouts.concat(modes) : modes.concat(layouts);
        return groups.filter(choice => choice.key === selected).concat(groups.filter(choice => choice.key !== selected));
    }

    onLayoutKeysChanged: {
        if (!root.layoutKeys.includes(root.selectedLayoutKey))
            root.selectedLayoutKey = root.layoutKeys[0] || "";
    }

    signal pulseColorSelected(string value)
    signal animationRequested(bool enabled)
    signal singleLayoutRequested(bool enabled)
    signal keycapStyleRequested(bool enabled)
    signal perWindowLayoutsRequested(bool enabled)
    signal newWindowLayoutRequested(string key)
    signal shortcutEditRequested()
    signal layoutLabelEdited(string key, string value)
    signal backRequested()
    signal closeRequested()
    signal focusRequested()

    spacing: Style.space(8)

    function labelForLayout(key) {
        const label = root.layoutLabels[key];
        return typeof label === "string" && label.length <= root.maxLayoutLabelLength ? label : "";
    }

    function beginEditing() {
        customColorField.text = root.pulseColor;
        root.customColorEditorVisible = PulseColor.presetForColor(root.pulseColor) === "custom";
    }

    function endEditing() {
        root.customColorEditorVisible = false;
    }

    function selectPresetColor(value) {
        root.customColorEditorVisible = false;
        root.pulseColorSelected(value);
        customColorField.text = root.pulseColor;
        root.focusRequested();
    }

    function openCustomColorEditor() {
        root.customColorEditorVisible = true;
        customColorField.text = root.pulseColor;
        Qt.callLater(function () {
            customColorField.selectAll();
            customColorField.forceActiveFocus();
        });
    }

    function applyPulseColor(value) {
        if (!PulseColor.isPulseColor(value))
            return;
        root.pulseColorSelected(value);
        customColorField.text = root.pulseColor;
        root.closeRequested();
    }

    Item {
        width: parent.width
        implicitHeight: Math.max(pulseColorHeader.implicitHeight, animationToggleRow.implicitHeight)

        PanelSectionHeader {
            id: pulseColorHeader
            text: "Pulse color"
            foreground: root.foreground
            fontFamily: root.fontFamily
            fontSize: Style.font.bodySmall
            anchors.left: pulseColorHeader.parent.left
            anchors.verticalCenter: pulseColorHeader.parent.verticalCenter
        }

        Row {
            id: animationToggleRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Math.round(pulseColorHeader.topPadding / 2)
            spacing: Style.space(5)

            Text {
                id: animationToggleLabel
                text: "Animation"
                color: root.animationEnabled ? root.foreground : Qt.darker(root.foreground, 1.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                anchors.verticalCenter: animationToggleLabel.parent.verticalCenter
            }

            ToggleSwitch {
                id: animationToggle
                anchors.verticalCenter: animationToggleLabel.verticalCenter
                trackHeight: root.compactToggleHeight
                cursorPad: Style.space(3)
                checked: root.animationEnabled
                foreground: root.foreground
                onToggled: root.animationRequested(!animationToggle.checked)

                Tip {
                    visible: animationToggle.containsMouse
                    text: root.animationEnabled ? "Disable the layout-change animation" : "Enable the layout-change animation"
                    fontFamily: root.fontFamily
                }
            }
        }
    }

    ColorDropdown {
        id: colorDropdown
        width: parent.width
        enabled: root.animationEnabled
        opacity: root.animationEnabled ? 1 : 0.35
        value: root.customColorEditorVisible ? "custom" : PulseColor.presetForColor(root.pulseColor)
        customColor: PulseColor.isPulseColor(customColorField.text) ? PulseColor.normalizedPulseColor(customColorField.text) : root.pulseColor
        presets: PulseColor.colorPresets
        foreground: root.foreground
        fontFamily: root.fontFamily
        onChanged: function (value) {
            if (value === "custom")
                root.openCustomColorEditor();
            else
                root.selectPresetColor(value);
        }
    }

    Row {
        id: customColorRow
        visible: root.customColorEditorVisible
        width: parent.width
        spacing: Style.space(6)
        enabled: root.animationEnabled
        opacity: root.animationEnabled ? 1 : 0.35

        TextEntry {
            id: customColorField
            readonly property bool acceptableInput: PulseColor.isPulseColor(text)
            width: customColorRow.width - applyColorButton.width - customColorRow.spacing
            placeholderText: "#RRGGBB"
            foreground: root.foreground
            font.family: root.fontFamily
            onAccepted: root.applyPulseColor(customColorField.text)
            Keys.onEscapePressed: root.backRequested()
        }

        Button {
            id: applyColorButton
            text: "Apply"
            foreground: root.foreground
            fontFamily: root.fontFamily
            fontSize: Style.font.bodySmall
            bordered: true
            focusable: true
            enabled: customColorField.acceptableInput
            onClicked: root.applyPulseColor(customColorField.text)
        }
    }

    Text {
        visible: root.animationEnabled && root.customColorEditorVisible && customColorField.text !== "" && !customColorField.acceptableInput
        width: parent.width
        text: "Use #RRGGBB, for example #2aa198."
        color: Qt.darker(root.foreground, 1.4)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
    }

    Text {
        visible: !root.animationEnabled
        width: parent.width
        text: "Please enable animations first."
        color: root.urgent
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
    }

    PanelSeparator {
        foreground: root.foreground
    }

    PanelSectionHeader {
        text: "Keyboard layouts & shortcut"
        foreground: root.foreground
        fontFamily: root.fontFamily
        fontSize: Style.font.bodySmall
    }

    Item {
        width: parent.width
        implicitHeight: Math.max(shortcutText.implicitHeight, shortcutControl.implicitHeight)

        Text {
            id: shortcutText
            anchors.left: parent.left
            anchors.right: shortcutControl.left
            anchors.rightMargin: Style.space(6)
            anchors.verticalCenter: parent.verticalCenter
            text: root.shortcutLabel
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
        }

        Item {
            id: shortcutControl
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: singleLayoutToggle.implicitWidth
            implicitHeight: editShortcutButton.implicitHeight

            PanelActionButton {
                id: editShortcutButton
                anchors.centerIn: parent
                foreground: root.foreground
                fontFamily: root.fontFamily
                fontSize: Style.font.bodySmall
                size: singleLayoutToggle.trackWidth
                bordered: true
                focusable: true
                onClicked: root.shortcutEditRequested()
                onHovered: function (isHovered) {
                    shortcutTip.visible = isHovered;
                }

                Tip {
                    id: shortcutTip
                    text: "Edit layouts and keybinding shortcut"
                    fontFamily: root.fontFamily
                }

                Text {
                    id: shortcutGear
                    readonly property rect glyphBounds: shortcutGearMetrics.tightBoundingRect
                    x: (editShortcutButton.width - glyphBounds.width) / 2 - glyphBounds.x
                    y: (editShortcutButton.height - glyphBounds.height) / 2 - baselineOffset - glyphBounds.y
                    text: "󰒓"
                    textFormat: Text.PlainText
                    color: editShortcutButton.foreground
                    font.family: editShortcutButton.fontFamily
                    font.pixelSize: editShortcutButton.fontSize

                    TextMetrics {
                        id: shortcutGearMetrics
                        font: shortcutGear.font
                        text: shortcutGear.text
                    }
                }
            }
        }
    }

    Item {
        width: parent.width
        implicitHeight: Math.max(singleLayoutLabel.implicitHeight, singleLayoutToggle.implicitHeight)

        Text {
            id: singleLayoutLabel
            anchors.left: singleLayoutLabel.parent.left
            anchors.right: singleLayoutToggle.left
            anchors.rightMargin: Style.space(6)
            anchors.verticalCenter: singleLayoutLabel.parent.verticalCenter
            text: "Show with one layout"
            elide: Text.ElideRight
            color: root.showSingleLayout ? root.foreground : Qt.darker(root.foreground, 2.3)
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
        }

        ToggleSwitch {
            id: singleLayoutToggle
            anchors.right: singleLayoutToggle.parent.right
            anchors.verticalCenter: singleLayoutLabel.verticalCenter
            trackHeight: root.compactToggleHeight
            cursorPad: Style.space(3)
            checked: root.showSingleLayout
            foreground: root.foreground
            onToggled: root.singleLayoutRequested(!singleLayoutToggle.checked)

            Tip {
                visible: singleLayoutToggle.containsMouse
                text: root.showSingleLayout ? "Hide when only one layout is configured" : "Keep visible when only one layout is configured"
                fontFamily: root.fontFamily
            }
        }
    }

    Item {
        width: parent.width
        implicitHeight: Math.max(keycapLabel.implicitHeight, keycapToggle.implicitHeight)

        Text {
            id: keycapLabel
            anchors.left: parent.left
            anchors.right: keycapToggle.left
            anchors.rightMargin: Style.space(6)
            anchors.verticalCenter: parent.verticalCenter
            text: "Keycap style"
            elide: Text.ElideRight
            color: root.keycapStyle ? root.foreground : Qt.darker(root.foreground, 2.3)
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
        }

        ToggleSwitch {
            id: keycapToggle
            anchors.right: parent.right
            anchors.verticalCenter: keycapLabel.verticalCenter
            trackHeight: root.compactToggleHeight
            cursorPad: Style.space(3)
            checked: root.keycapStyle
            foreground: root.foreground
            onToggled: root.keycapStyleRequested(!keycapToggle.checked)

            Tip {
                visible: keycapToggle.containsMouse
                text: root.keycapStyle ? "Show the plain bar label" : "Show the bar label as a keycap"
                fontFamily: root.fontFamily
            }
        }
    }

    Item {
        width: parent.width
        implicitHeight: Math.max(perWindowLabel.implicitHeight, perWindowToggle.implicitHeight)

        Text {
            id: perWindowLabel
            anchors.left: perWindowLabel.parent.left
            anchors.right: perWindowToggle.left
            anchors.rightMargin: Style.space(6)
            anchors.verticalCenter: perWindowLabel.parent.verticalCenter
            text: "Activate per-window layouts"
            elide: Text.ElideRight
            color: root.perWindowLayoutsActive ? root.foreground : Qt.darker(root.foreground, 2.3)
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
        }

        ToggleSwitch {
            id: perWindowToggle
            anchors.right: perWindowToggle.parent.right
            anchors.verticalCenter: perWindowLabel.verticalCenter
            trackHeight: root.compactToggleHeight
            cursorPad: Style.space(3)
            enabled: root.trackerSupportKnown && root.trackerSupported
            checked: root.perWindowLayoutsActive
            foreground: root.foreground
            onToggled: root.perWindowLayoutsRequested(!perWindowToggle.checked)

            Tip {
                visible: perWindowToggle.containsMouse
                text: root.trackerSupported ? (root.perWindowLayoutsActive ? "Use one layout across all windows" : "Remember the layout used in each window") : "Per-window layouts are unavailable on this system"
                fontFamily: root.fontFamily
            }
        }
    }

    Item {
        width: parent.width
        implicitHeight: Math.max(newWindowLabel.implicitHeight, newWindowDropdown.implicitHeight)
        enabled: root.perWindowLayoutsActive
        opacity: enabled ? 1 : 0.35

        Text {
            id: newWindowLabel
            anchors.left: parent.left
            anchors.right: newWindowDropdown.left
            anchors.rightMargin: Style.space(6)
            anchors.verticalCenter: parent.verticalCenter
            text: "New windows use"
            elide: Text.ElideRight
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
        }

        LayoutDropdown {
            id: newWindowDropdown
            anchors.right: parent.right
            width: layoutDropdown.width
            // the XKB names, as custom labels are only for display
            options: root.newWindowChoices.map(choice => choice.label)
            optionTips: root.newWindowChoices.map(choice => choice.tip)
            selectedIndex: 0
            value: newWindowDropdown.options[newWindowDropdown.selectedIndex]
            tooltip: "The layout a new window starts with.\n"
                     + "Pick a layout to always start with that one.\n"
                     + "A window keeps its own once you switch."
            foreground: root.foreground
            fontFamily: root.fontFamily
            onIndexSelected: function (index) {
                root.newWindowLayoutRequested(root.newWindowChoices[index].key);
            }
        }
    }

    PanelSeparator {
        foreground: root.foreground
    }

    PanelSectionHeader {
        text: "Layout labels"
        foreground: root.foreground
        fontFamily: root.fontFamily
        fontSize: Style.font.bodySmall
    }

    FocusScope {
        id: layoutLabelEditor
        width: parent.width
        implicitHeight: layoutAliasColumn.implicitHeight
        Keys.onEscapePressed: root.backRequested()

        Column {
            id: layoutAliasColumn
            width: parent.width
            spacing: Style.space(6)

            Text {
                width: parent.width
                text: "Leave blank to use default XKB name."
                color: Qt.darker(root.foreground, 1.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                wrapMode: Text.WordWrap
            }

            Row {
                width: parent.width
                spacing: Style.space(6)

                LayoutDropdown {
                    id: layoutDropdown
                    width: Math.round((parent.width - parent.spacing) / 2)
                    options: root.layoutKeys
                    value: root.selectedLayoutKey
                    enabled: root.layoutKeys.length > 0
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    onChanged: function (key) {
                        if (key !== root.selectedLayoutKey) {
                            root.layoutLabelEdited(root.selectedLayoutKey, layoutAliasField.text);
                            root.selectedLayoutKey = key;
                        }
                    }
                }

                TextEntry {
                    id: layoutAliasField
                    width: parent.width - layoutDropdown.width - parent.spacing
                    height: layoutDropdown.implicitHeight
                    placeholderText: "Auto"
                    text: root.labelForLayout(root.selectedLayoutKey)
                    enabled: root.selectedLayoutKey !== ""
                    foreground: root.foreground
                    font.family: root.fontFamily
                    onEditingFinished: root.layoutLabelEdited(root.selectedLayoutKey, text)
                    Keys.onEscapePressed: {
                        text = Qt.binding(function () { return root.labelForLayout(root.selectedLayoutKey); });
                        root.backRequested();
                    }
                }
            }
        }
    }

    PanelSeparator {
        foreground: root.foreground
    }

    Button {
        id: backButton
        width: implicitWidth + backChevron.implicitWidth + Style.space(4)
        text: "Back"
        foreground: root.foreground
        fontFamily: root.fontFamily
        fontSize: Style.font.bodySmall
        leftAlign: true
        bordered: true
        focusable: true
        onClicked: root.backRequested()

        Text {
            id: backChevron
            anchors.right: parent.right
            anchors.rightMargin: backButton.horizontalPadding
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            color: backButton.foreground
            font.family: backButton.fontFamily
            font.pixelSize: backButton.fontSize
        }
    }
}
