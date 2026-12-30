# Teleskop

A small, fast launcher in the style of Raycast, for Linux and macOS. Press a shortcut, type a few letters, press Enter.

It finds apps, files and folders, does sums, runs a few system commands (lock, sleep, restart) and searches the web. Each of those is a plugin.

## Install on a Mac

You need macOS 15 or newer and a Mac with Apple silicon (M1 or later).

1. Download the `.dmg` from the [latest release](https://github.com/ruqqq/teleskop/releases/latest) and open it.
2. Drag Teleskop to Applications and open it there.
3. Press **Option+Space** to open or close it from then on.
4. To have it ready after every restart, search for "Start Teleskop at Login" and press Enter.

Teleskop has no Dock icon and no menu. To stop it, search for "Quit Teleskop". To remove it, first choose "Stop Starting Teleskop at Login", then quit it and move the app to the Trash.

Teleskop has no accounts and collects nothing. It goes online only when you choose a web search, and then through your browser.

## Install on Linux, or build it yourself

You need [Blood](https://blood-lang.org) 0.0.27 and a C compiler: Clang 16 or newer on Linux, Xcode Command Line Tools 16.3 or newer on a Mac.

```sh
./build.sh      # check, test and build into bin/teleskop
./install.sh    # copy it into place, start it, and start it at every login
```

`./install.sh remove` undoes the second step. On a Mac, use either this or the download, not both.

## Use

| Key | Does |
|---|---|
| Option+Space (Alt+Space on Linux) | Open or close |
| Up, Down, Tab, Ctrl+P, Ctrl+N | Move the selection |
| Enter | Open, run or copy |
| Cmd+Enter (Ctrl+Enter on Linux) | The second action, such as "Show in folder" |
| Escape | Clear the text, then close |

### Search like in fzf

Letters may be spread out, and words can be in any order: `code vis` finds Visual Studio Code. Files and folders are found by their whole path, so `tele core` finds `teleskop/core`. Teleskop never looks inside files.

| Type | To find |
|---|---|
| `tele core` | Both words |
| `'core` | Exactly these letters, side by side |
| `^tele` | Names that start with it |
| `.pdf$` | Names that end with it |
| `!test` | Not this; add it to another word |
| `.pdf$ \| .docx$` | Either one |
| `teleskop/` | What is in that folder |
| `Mail` | Capitals matter once you type one |

These are the rules of [fzf](https://github.com/junegunn/fzf), with two differences: `^` means the start of the name rather than of the path, and what is inside a matching folder is listed only if you type the slash.

### Change the shortcut and other settings

Search for "Teleskop Settings" and press Enter. That opens `~/.config/teleskop/config.toml`, where each line has a `#` in front until you change it:

```toml
hotkey = "cmd+space"
```

On a Mac, a change works a second or two after you save it, once the window is closed. If there is a mistake in it, the old settings stay and Teleskop says why the next time it opens. On Linux, restart Teleskop after a change. [config.example.toml](config.example.toml) lists every setting.

### If the shortcut is taken

GNOME uses Alt+Space for its window menu. Teleskop then uses **Ctrl+Alt+Space** and tells you so. To get Alt+Space, free it and restart Teleskop:

```sh
gsettings set org.gnome.desktop.wm.keybindings activate-window-menu "[]"
```

On a Mac, two programs can hold the same shortcut and macOS doesn't tell either of them, so Teleskop can't warn you. ChatGPT, for example, also uses Option+Space. If something else opens, change the shortcut there, or set another one for Teleskop in its settings.

For Cmd+Space, first turn it off in Spotlight (System Settings, Keyboard, Keyboard Shortcuts) and in Raycast if you have it.

On Wayland, programs can't claim a shortcut for themselves. Add one for the command `teleskop toggle` in the desktop's keyboard settings. The window itself needs XWayland, and Wayland is untested.

### Folder access on a Mac

The first time Teleskop looks for files, macOS asks whether it may read Desktop, Documents, Downloads and so on. The search for new files waits until you answer; apps, sums and commands work meanwhile. If you refuse, files in that folder are left out and nothing else changes. To change your mind, use System Settings, Privacy & Security, Files and Folders.

If you build Teleskop yourself, macOS may ask again after each build, because it counts as a different program.

## Where things are

```
core/            Everything that is the same on both systems. Never opens a window.
  plugin.blood     What a plugin is. Read this first.
  registry.blood   The list of plugins
  plugins/         One file per plugin
  launcher.blood   What the window holds: text, rows, selection
  query.blood      What can be typed: the rules of fzf
  search.blood     Scoring and ranking
  settings.blood   Writes the first settings file and notices changes to it
  file_index.blood The file list, laid out for fast searching
  file_scan.blood  Looks at the disk, and only at folders that changed if it can
  file_search.blood  Finds files and folders by their path
  refresher.blood  Rebuilds the plugins in the background
  theme.blood      Colours and sizes for both windows
linux/           The X11 window. Start at app.blood, the event loop.
macos/           The macOS window. Start at window.blood, the event loop.
  bundle/          What turns the program into an app: its icon and Info.plist
```

`core` knows nothing about windows, and the two windows know nothing about each other. Files ending in `_tests.blood` double as examples of how to use the file they are named after.

## Add a plugin

Plugins are compiled in, so adding one means rebuilding, which takes seconds. As an example, here is one that opens a world clock.

**1.** Write `core/plugins/clock.blood`:

```blood
/// Opens a world clock in the browser when you type "time".
namespace teleskop.clock

@derive(Copy)
pub struct Clock {}

impl teleskop.Plugin for Clock {
    fn search(_p: Clock, mut s: teleskop.Search) {
        if s.text.is_empty() { return }
        // How well does what was typed match "World time"? If it doesn't, add nothing.
        let score = s.score("World time") ?? return
        s.add(teleskop.Item {
            title: "World time"
            subtitle: "Open time.is"
            kind: .Web
            score
            action: .Open("https://time.is")
        })
    }
}
```

**2.** List it in `core/registry.blood`: a field in `Plugins`, a value in `build`, and a line in `search`.

```blood
clock: teleskop.clock.Clock             // in `Plugins`
clock: teleskop.clock.Clock {}          // in `build`
p.clock.search(mut s)                   // in `search`
```

**3.** Try it without opening a window, then build:

```sh
./build.sh && bin/teleskop search time
```

`search` runs on every keystroke, so do slow work, such as reading files, when the plugin is built. `apps.blood` shows how.

## Change the look

Edit `core/theme.blood`. On Linux you can save a picture of the window without opening it:

```sh
bin/teleskop preview firefox window.png
```

## Reading Blood for the first time

| You see | It means |
|---|---|
| `fn f(x: T)` | `x` is only looked at |
| `fn f(mut x: T)`, called as `f(mut x)` | `f` changes `x` |
| `move x` | `x` is handed over; the caller can't use it any more |
| `needs { std.sys.Fs }` | This function uses the disk. Without it, it can't |
| `fails { E }`, `f()?` | It can fail; `?` passes the failure on |
| `a ?? b` | `a`, or `b` if there is nothing in `a` |
| `x is .Some(y)` | True if `x` holds something, which is then `y` |
| `priv` | Only for the same namespace |
| `.Name(...)` | One of the choices of an `enum` |

`blood guide` explains the language and `blood guide std` the library. Blood is young and changes between versions, so `workspace.blood` pins the one this was written for.

## Speed

Linux was measured with 12 cores and 462,000 files listed, on a virtual screen. The Mac was measured on its real screen at 60 frames per second.

| | Linux | macOS |
|---|---|---|
| Shortcut to window on screen | 4 to 8 ms | about 33 ms, of which Teleskop takes 6 to 10 |
| Searching apps and 512,000 paths, for one key press | not measured | 3 to 10 ms for most searches, 15 to 35 for several short words |
| Reading every folder, in the background, at the start and once a day | about 1 s | about 2 s of processor time, more the first time |
| Looking for new files when the window opens, in the background | not measured | about 0.2 s of processor time |
| Processor use while hidden | none | under 0.1% |
| Memory while hidden | not measured | about 40 MB, or 65 MB once the window has been used, with 512,000 files listed |

## Known limits

- On a Mac, "Lock Screen", "Sleep", a second display and refusing access to a folder haven't been tried yet. Please [report](https://github.com/ruqqq/teleskop/issues) what doesn't work.
- "Lock Screen" on a Mac turns off the display. Whether it then asks for a password depends on your Lock Screen settings.
- On Linux, Teleskop is tested on X11 only.
- Files, folders and commands show a coloured tile instead of an icon. On Linux so do the few apps whose icon can't be found.
- On Linux, a new icon theme shows after you restart Teleskop.
- On Linux, text you copied from Teleskop is gone when Teleskop quits, unless a clipboard manager runs.
- Files that appear while Teleskop runs are found the next time you open it after a minute, or at once with "Refresh Teleskop".

## Make a release

`macos/release.sh` builds, signs and notarizes the disk image; the top of the file says what it needs. The version says when it was released: year, month, then day and hour together. `2026.12.3014` is 30 December 2026 at 14:00, and `2027.1.509` is 5 January at 09:00, because no part may start with a zero. It is in the three `package.blood` files.

## Licence

[MIT](LICENSE)
