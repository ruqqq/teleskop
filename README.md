# Teleskop

A small, fast launcher in the style of Raycast, for Linux and macOS. Press a shortcut, type a few letters, press Enter.

It finds apps, files and folders, does sums, runs a few system commands (lock, sleep, restart) and searches the web. Each of those is a plugin.

| | Linux (X11) | macOS |
|---|---|---|
| State | Working and tested | Type-checked and tested without a screen. **Never yet run on a Mac**: see [docs/MAC_HANDOFF.md](docs/MAC_HANDOFF.md) |

## Install

You need [Blood](https://blood-lang.org) 0.0.27 and a C compiler: Clang 16 or newer on Linux, Xcode Command Line Tools 16.3 or newer on a Mac.

```sh
./build.sh      # check, test and build into bin/teleskop
./install.sh    # copy it into place, start it, and start it at every login
```

`./install.sh remove` undoes the second step.

## Use

| Key | Does |
|---|---|
| Alt+Space (Option+Space) | Open or close |
| Up, Down, Tab, Ctrl+P, Ctrl+N | Move the selection |
| Enter | Open, run or copy |
| Ctrl+Enter (Cmd+Enter) | The second action, such as "Show in folder" |
| Escape | Clear the text, then close |

Settings go in `~/.config/teleskop/config.toml`. [config.example.toml](config.example.toml) lists them all.

### If the shortcut is taken

GNOME uses Alt+Space for its window menu. Teleskop then uses **Ctrl+Alt+Space** and tells you so. To get Alt+Space, free it and restart Teleskop:

```sh
gsettings set org.gnome.desktop.wm.keybindings activate-window-menu "[]"
```

On Wayland, programs can't claim a shortcut for themselves. Add one for the command `teleskop toggle` in the desktop's keyboard settings. The window itself needs XWayland, and Wayland is untested.

## Where things are

```
core/            Everything that is the same on both systems. Never opens a window.
  plugin.blood     What a plugin is. Read this first.
  registry.blood   The list of plugins
  plugins/         One file per plugin
  launcher.blood   What the window holds: text, rows, selection
  search.blood     Scoring and ranking
  file_index.blood The file list, laid out for fast searching
  refresher.blood  Rebuilds the plugins in the background
  theme.blood      Colours and sizes for both windows
linux/           The X11 window. Start at app.blood, the event loop.
macos/           The macOS window. Start at window.blood, the event loop.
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

Measured on Linux, 12 cores, with 462,000 files listed, on a virtual screen:

| | |
|---|---|
| Shortcut to window on screen | 4 to 8 ms |
| Key press to new results on screen | 4 to 18 ms |
| Looking through the whole disk, in the background | about 1 s |
| Processor use while hidden | none |

## Known limits

- Rows show coloured tiles with letters, not the apps' real icons.
- On Linux, text you copied from Teleskop is gone when Teleskop quits, unless a clipboard manager runs.
- Files that appear while Teleskop runs are found the next time you open it after a minute, or at once with "Refresh Teleskop".
