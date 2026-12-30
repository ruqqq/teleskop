#!/bin/sh
# Installs Teleskop for this user and starts it at login. "./install.sh remove" undoes that.
# Run ./build.sh first.
set -eu
cd "$(dirname "$0")"
action="${1:-install}"
case "$action" in
    install) [ -x bin/teleskop ] || { echo "Run ./build.sh first." >&2; exit 1; } ;;
    remove) ;;
    *) echo "Usage: ./install.sh [remove]" >&2; exit 1 ;;
esac

install_linux() {
    program="$HOME/.local/bin/teleskop"
    autostart="${XDG_CONFIG_HOME:-$HOME/.config}/autostart/teleskop.desktop"
    # An older one may be running, and would keep the shortcut.
    [ ! -x "$program" ] || "$program" quit 2>/dev/null || true
    if [ "$action" = remove ]; then
        rm -f "$program" "$autostart"
        echo "Removed. Settings and the file list are still in ~/.config/teleskop and ~/.cache/teleskop."
        return
    fi
    mkdir -p "$(dirname "$program")" "$(dirname "$autostart")"
    install -m 755 bin/teleskop "$program"
    cat > "$autostart" <<END
[Desktop Entry]
Type=Application
Name=Teleskop
Comment=Find and open apps, files and folders
Exec="$program"
NoDisplay=true
END
    nohup "$program" >/dev/null 2>&1 &
    echo "Installed and started. Press Alt+Space."
    echo "If the desktop uses that already, a message names the shortcut that works instead."
}

install_macos() {
    app="$HOME/Applications/Teleskop.app"
    agent="$HOME/Library/LaunchAgents/teleskop.plist"
    launchctl bootout "gui/$(id -u)" "$agent" 2>/dev/null || true
    if [ "$action" = remove ]; then
        rm -rf "$app"
        rm -f "$agent"
        echo "Removed. Settings and the file list are still in ~/.config/teleskop and ~/.cache/teleskop."
        return
    fi
    mkdir -p "$app/Contents/MacOS" "$(dirname "$agent")"
    install -m 755 bin/teleskop "$app/Contents/MacOS/teleskop"
    # LSUIElement: no icon in the Dock and no menu bar of its own.
    cat > "$app/Contents/Info.plist" <<END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleName</key><string>Teleskop</string>
    <key>CFBundleIdentifier</key><string>local.teleskop</string>
    <key>CFBundleExecutable</key><string>teleskop</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict></plist>
END
    # Signed for this computer only, so that macOS remembers which folders you let it read.
    codesign --force --sign - "$app"
    cat > "$agent" <<END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>Label</key><string>teleskop</string>
    <key>ProgramArguments</key><array><string>$app/Contents/MacOS/teleskop</string></array>
    <key>RunAtLoad</key><true/>
    <key>ProcessType</key><string>Interactive</string>
</dict></plist>
END
    launchctl bootstrap "gui/$(id -u)" "$agent"
    echo "Installed and started. Press Option+Space, or the shortcut in ~/.config/teleskop/config.toml."
}

case "$(uname)" in
    Darwin) install_macos ;;
    Linux) install_linux ;;
    *) echo "Only Linux and macOS are supported." >&2; exit 1 ;;
esac
