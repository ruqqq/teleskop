#!/bin/sh
# Puts a built program into an app: make_app.sh <program> <Teleskop.app>. Signing is up to the caller.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
program="$1"
app="$2"
version="$(sed -n 's/^ *version: "\(.*\)"/\1/p' "$here/../package.blood")"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$program" "$app/Contents/MacOS/teleskop"
install -m 644 "$here/Teleskop.icns" "$app/Contents/Resources/Teleskop.icns"
sed "s/VERSION/$version/" "$here/Info.plist" > "$app/Contents/Info.plist"
# Parts of Blood end up inside the program, and its licence asks for this.
blood_version="$(sed -n 's/^ *toolchain: "\(.*\)"/\1/p' "$here/../../workspace.blood")"
blood="$HOME/.blood/toolchains/v$blood_version"
mkdir -p "$app/Contents/Resources/licenses"
install -m 644 "$here/../../LICENSE" "$app/Contents/Resources/licenses/Teleskop.txt"
install -m 644 "$blood/LICENSE" "$app/Contents/Resources/licenses/Blood.txt"
install -m 644 "$blood/THIRD-PARTY-NOTICES.md" "$blood/UNICODE-LICENSE.txt" "$app/Contents/Resources/licenses/"
