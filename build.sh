#!/bin/sh
# Checks, tests and builds Teleskop into bin/teleskop. Run it after every change.
set -eu
cd "$(dirname "$0")"
PATH="$HOME/.blood/bin:$PATH"

if ! command -v blood >/dev/null; then
    echo "Blood is not installed. See https://blood-lang.org" >&2
    exit 1
fi
case "$(uname)" in
    Darwin) entry=teleskop_macos.main ;;
    Linux) entry=teleskop_linux.main ;;
    *) echo "Only Linux and macOS are supported." >&2; exit 1 ;;
esac

blood check
blood test
mkdir -p bin
blood build "$entry" --release -o bin/teleskop
