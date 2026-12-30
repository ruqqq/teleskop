# Handoff: finish the macOS version

Paste the prompt below into a coding agent running on the Mac, from the root of this repository.

---

You are finishing the macOS version of Teleskop, a small Raycast-style launcher written in Blood (https://blood-lang.org, version 0.0.27). Read `README.md` first, then `core/plugin.blood`, `macos/window.blood`, `macos/app.blood` and `macos/view.blood`.

**The user's goals.** It opens instantly from a global shortcut, searches apps, files and folders very fast, and everything is a plugin (recompiling to add one is fine). Interactions should be delightful. The user is new to Blood and wants code that people find easy to read, maintain and extend: small, clearly named files, short comments that explain why, and tests that serve as examples.

**Where it stands.**
- Linux is finished: built, driven with real key presses on a virtual screen, and measured. Use it as the reference for behaviour (`linux/app.blood`) and looks (`linux/draw.blood`).
- `core/` is shared, tested, and used by both.
- `macos/` was written on Linux. It type-checks, and its screenless tests pass (`macos/app_tests.blood`: typing, arrows, Enter, Escape, clicks, hover, shortcut). **It has never been linked, launched or seen on a Mac.** Treat everything about the real window as unproven.

**Set up.**
1. Install Xcode Command Line Tools 16.3 or newer, and Blood 0.0.27. Ask the user before installing, and read the install script before running it.
2. Blood is young and its syntax changes, so don't rely on memory. Read `~/.blood/toolchains/v0.0.27/share/skill/SKILL.md`, and use `blood guide <topic>` (`ui`, `ffi`, `std`). The source of the `ui` package lands in `~/.cache/blood/v1/pkgs/`; its `mac/shell_mac.m` is the truth about what the window does.
3. Run `./build.sh`, then `bin/teleskop` from a terminal, and press Option+Space.

**Check these first. They are the likeliest to be wrong.**
1. Does it link and start, and does the shortcut open the panel? Codes are in `macos/key_codes.blood`, copied from memory of `HIToolbox/Events.h`: compare them with the real header.
2. Does typing reach the field right after opening, every time? The panel is `NonActivating`; if it doesn't get the keyboard, try `PanelFocus.Activating` with `hide_to_app`.
3. After closing, does the previous app have the keyboard again?
4. Does a click elsewhere close it? `Session.each_turn` relies on `panel_has_key_focus`. Make sure it doesn't close itself in the first moments after opening.
5. Are the corners round and see-through, with a shadow? The panel's root has a radius and a border, but whether `ui` clears what is outside it is unknown.
6. Is it placed well: middle of the screen with the mouse, 20% from the top? See `Session.place`. macOS measures from the bottom left.
7. Do the highlight's glide and the field's caret look right? The glide uses `animate: true` in `draw_highlight`. New results should appear in place, not slide. Linux also scrolls the list smoothly and shows a thin scrollbar (`core/motion.blood`); macOS doesn't yet, and has no mouse wheel support in the list.
8. Do long names and paths fit? `ui` wraps text rather than shortening it, so `draw_row` cuts by letter count (`LONGEST_LINE`), which is only an estimate.
9. Does the first scan make macOS ask for access to Desktop, Documents, Downloads and so on? Handle a refusal quietly and explain it in the README.
10. Do these work: opening apps, files and folders, Cmd+Enter to show in Finder, copying a sum, the "Copied" notice, and lock and sleep? "Lock Screen" uses `pmset displaysleepnow`, which locks only if the user's settings ask for a password. Restart and shut down must ask first; test them only up to the question.
11. Does `./install.sh` work? It makes `~/Applications/Teleskop.app` and a LaunchAgent. It has never been run on a Mac. Ask the user before running it, because it changes what starts at login.

**Then** measure from shortcut to visible window and from key press to new results, and compare with the README's numbers. Check processor use while hidden: the loop wakes once a second (`WAIT_HIDDEN_MS`).

**Worth proposing to the user afterwards:** real app icons, and a `teleskop toggle` command on the Mac like the one in `linux/control.blood`.

**Rules.**
- Keep `core/` free of anything about windows, and run `blood check`, `blood test` and `blood lint` before calling anything done. The Linux package must keep passing its checks and tests on the Mac, where it can't be linked.
- Say plainly what you tried on the real screen and what you didn't.
- Update the README's state table and delete this file when the Mac version works.
- Don't commit or push unless the user asks.
