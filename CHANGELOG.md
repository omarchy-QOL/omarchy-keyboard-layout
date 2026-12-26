# Changelog

Notable changes to Keyboard Layout Pulse are documented here.

## 0.3.0 - 2026-12-26

- The gear beside the shortcut opens the keyboard configuration in the editor
  you chose in Omarchy. It always used Neovim before. A notification names the
  line.

## 0.2.11 - 2026-12-26

- Per-window layouts and the keyboard viewer work on a cloned or replaced bar
  too, reported in
  [#34](https://github.com/omarchy-QOL/omarchy-keyboard-layout/issues/34) and
  contributed in
  [#35](https://github.com/omarchy-QOL/omarchy-keyboard-layout/pull/35) by
  [jnethub](https://github.com/jnethub), with commits as
  [jxiphoid](https://github.com/jxiphoid).
- Keep the remembered window layouts when a display is connected.

## 0.2.10 - 2026-12-23

- Add **Per app** to **New windows use**, so a new window starts on
  the layout last chosen in that app, also after a restart, requested in
  [#29](https://github.com/omarchy-QOL/omarchy-keyboard-layout/issues/29) and
  contributed in
  [#30](https://github.com/omarchy-QOL/omarchy-keyboard-layout/pull/30) by
  [workerafelixaacc-lang](https://github.com/workerafelixaacc-lang), with
  commits as [ai-am-ai](https://github.com/ai-am-ai).
- Explain **Current** and **Per app** in tooltips, and list the current choice
  first in **New windows use**.
- Plugging in a keyboard, or a device that acts like one, can count as a switch
  to the first layout for the app in front; switch once to put it right.

## 0.2.9 - 2026-11-21

- Add a **New windows use** setting for per-window layouts, so a window
  without a remembered layout opens on a chosen layout instead of the one that
  is currently active, contributed by
  [pageantry](https://github.com/pageantry) in
  [#27](https://github.com/omarchy-QOL/omarchy-keyboard-layout/pull/27).
- Add tooltips to the layout menu, to **Keycap style** and to the new setting,
  and show the plugin's tooltips after 200 ms instead of 400 ms.
- Move **Keycap style** above the per-window settings.
- Stop a binding loop warning when the panel is first opened.

## 0.2.8 - 2026-11-18

- Build the layout panel and the keyboard viewer the first time they are
  opened, instead of on every monitor when the shell starts, contributed by
  [Dielerorn](https://github.com/Dielerorn) in
  [#24](https://github.com/omarchy-QOL/omarchy-keyboard-layout/pull/24).
- Keep the keyboard viewer centred when its size changes, until it is moved.
- Undo a paste into a Settings text field on its own, without also undoing the
  typing around it.

## 0.2.7 - 2026-11-18

- Stop the Settings text fields from reading the whole clipboard on every
  clipboard change, which a huge or stuck clipboard could use to stall the
  shell. Paste now goes through `wl-paste`, limited to one short line.

## 0.2.6 - 2026-11-08

- Show Omarchy's layout switching shortcut, `Super + I` by default, in Settings.
  Installs without that binding keep showing the XKB shortcut.
- Keep the left border of dropdowns at fractional display scales.
- Line the bar label up with Omarchy's icons: plain capitals are sized from the
  icon height, the keycap matches it, and both share the icons' centre line at
  every display scale.

## 0.2.5 - 2026-11-04

- Refresh the preview with separate layout menu, settings, and keyboard panels.
- Clarify the optional on-screen keyboard in the marketplace description.

## 0.2.4 - 2026-11-03

- Add an interactive keyboard viewer with sticky modifiers, dead keys, and
  accent selection.
- Add custom layout labels, contributed by
  [plasmaStray](https://github.com/plasmaStray) in
  [#21](https://github.com/omarchy-QOL/omarchy-keyboard-layout/pull/21).
- Add an optional keycap style for the bar label, disabled by default.
- Select layouts from a dropdown that keeps the main menu open after a change.
- Place Emoji and View together above the separator and Settings. Both menus
  share a width, and either mouse button opens the layout menu.
- Keep viewer legends within their keys across layouts and font fallbacks.
- Fix Qt 6.12 colors, QML scopes, and laptop keyboard tracking, contributed by
  [Haamed](https://github.com/hamedemamimeybodi) in
  [#22](https://github.com/omarchy-QOL/omarchy-keyboard-layout/pull/22).
- Preserve per-window layout changes made through keyd.
- Retry pending shortcut queries after process launch failures and open the
  keyboard configuration at the shortcut's owning line.

## 0.2.3 - 2026-09-21

- Show variants in the bar and picker, such as `US(intl)` and `US(dvorak)`.
- Pulse on layout switches even when labels match or the keyboard changes.

## 0.2.2 - 2026-09-13

- Follow layout events from the physical keyboard in use and ignore hotkey-only
  devices, contributed by Alex Takitani (@alextakitani) in PR #13.
- Keep preferences in Omarchy's inline plugin settings and migrate legacy
  settings without overwriting newer values.
- Close the color menu from its trigger and after choosing a color.
- Run one per-window layout tracker across all displays through the Omarchy
  service API.
- Disable per-window tracking safely on non-x86-64 systems while keeping layout
  selection available.
- Add reproducible C and QML formatting and analysis tooling.
- Correct the installation URL and clarify runtime requirements.

## 0.2.1 - 2026-08-15

- Display Scroll Lock with a readable shortcut label.
- Clarify the available settings and per-window helper lifecycle.

## 0.2.0 - 2026-08-14

- Add optional per-window keyboard layout memory.
- Show the effective layout shortcut and refresh it whenever the menu opens.
- Add a single-layout visibility toggle and dim unavailable settings.
- Share shortcut formatting with other Omarchy QOL plugins.
- Add the plugin demo and refine its marketplace description.

## 0.1.1 - 2026-08-12

- Track configured layouts and the active physical keyboard reliably.
- Support keyboard device names beginning with a dash.
- Store preferences inside the plugin directory for clean removal.

## 0.1.0 - 2026-08-12

- Add the pulsing keyboard layout indicator, picker, color controls, and
  keyboard navigation.
