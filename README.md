# Keyboard Layout Pulse

![Keyboard layout menu and settings](preview.png)

Switch keyboard layouts from the Omarchy Quattro bar, with an optional color
pulse to make each change easy to spot. Add custom labels or open an on-screen
keyboard while keeping focus in your application.

## Requirements

- Omarchy Quattro >= 4.0.0
- One or more keyboard layouts in `~/.config/hypr/input.lua`
- x86-64, `json-c`, `libxkbcommon`, and `libutf8proc` for the keyboard viewer
  and per-window layouts
- `wtype` for click-to-type input
- `wl-clipboard` for pasting into the Settings text fields

The native helper is bundled for x86-64. Other architectures need a native
build for the viewer and per-window layouts; layout selection still works.

## Install

```bash
omarchy plugin add https://github.com/omarchy-QOL/omarchy-keyboard-layout.git --enable
```

The plugin replaces Omarchy's built-in keyboard widget. Disabling or removing
it restores the built-in widget in the same position.

## Use

- Left-click or right-click the bar label to open the layout menu.
- Select a layout, or scroll over the bar label to cycle through layouts.
- Choose **Emoji** for Omarchy's emoji picker or **View** for the keyboard
  viewer.
- Open **Settings** to customize the widget.

Variants appear in labels such as `US(intl)`. Under **Layout labels**, select a
layout and enter a custom label. Press Enter or leave the field to save; leave
it blank to restore the automatic label. Preferences survive restarts.

**Animation** is on by default. Choose a preset pulse color or enter a custom
six-digit hex color. Turn animation off to switch layouts without a pulse.

Enable **Show with one layout** to keep the widget visible when only one layout
is configured. **Keycap style** adds a compact background behind the bar label
and works with the pulse animation; it is off by default.

Enable **Activate per-window layouts** to remember each window's layout.
Automatic restores do not pulse. Turn it off to use one layout across windows.

While per-window layouts are active, **New windows use** picks the layout for
a window that has no remembered layout yet. **Current** keeps the layout that
is in use, which is the default; any configured layout can be chosen instead.

Choose **Per app** to start a new window on the layout you last switched to in
that app, also in later sessions. Apps without one keep the current layout.
Plugging in a keyboard, or a device that acts like one, can count as a switch
to the first layout for the app in front; switch once to put it right. Moving
between windows restores their own layouts without changing what the app
remembers, and windows that were already open when the shell started are not
switched. The layouts are saved by name in
`~/.local/state/keyboard-layout-pulse/app-layouts.json` (or under
`$XDG_STATE_HOME`).

Settings shows Omarchy's layout switching shortcut, `Super + I` by default since
Omarchy 4.5. Rebind it in `~/.config/hypr/bindings.lua`. Without that binding,
Settings shows the XKB shortcut from `kb_options` instead.

To change configured layouts or the XKB shortcut, use the gear beside the
shortcut to open `~/.config/hypr/input.lua` in your default editor. The plugin
reads this configuration without rewriting it.

## Keyboard viewer

The viewer follows the active layout and variant. Click keys to type into your
application without moving keyboard focus away from it.

- Click a modifier once for the next key; double-click to lock it.
- Hold a letter to choose an accent. Dead keys compose with the next key.
- Choose Auto, ANSI, ISO, ABNT, or JIS with the shape selector.
- Drag the top edge to move the viewer or the bottom corner to resize it.
- Use the close button to dismiss it.

Modifier buttons affect the viewer only. Physical key presses are not
highlighted.

## Demo

See layout switching and pulse colors in action:

<https://github.com/user-attachments/assets/9e631b8e-f155-45d1-9731-567414712d6a>

## Remove

```bash
omarchy plugin remove io.github.ilyazar.keyboard-layout --yes
```

Preferences are stored in Omarchy's `shell.json` and retained for reinstalling.
The layouts remembered per app stay in `~/.local/state/keyboard-layout-pulse/`;
delete that folder to forget them.

## Tests

CI runs the native and JavaScript tests on every push and pull request. The QML
tests need Quickshell and an installed Omarchy, so they only run locally:

```bash
make -C native all test
node --test tests/layout-state.test.mjs tests/keyboard-viewer.test.mjs
node tests/run-qml.mjs
```

Please leave `native/keyboard-layoutd` out of pull requests. The bundled helper
is rebuilt from source before merging.

## License

MIT
