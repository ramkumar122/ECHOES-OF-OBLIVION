#!/bin/sh
# Usage: tools/build/export.sh <macos|windows|linux|all>  -> builds/<platform>/ (release, no notarization)
set -e
cd "$(dirname "$0")/../.."
run() { # preset name, output path
	mkdir -p "$(dirname "$2")"
	godot --headless --path . --export-release "$1" "$2"
}
case "${1:-}" in
	macos) run macOS builds/macos/EchoesOfOblivion.app ;;
	windows) run "Windows Desktop" builds/windows/EchoesOfOblivion.exe ;;
	linux) run Linux builds/linux/EchoesOfOblivion.x86_64 ;;
	all) "$0" macos && "$0" windows && "$0" linux ;;
	*) echo "usage: $0 <macos|windows|linux|all>" >&2; exit 2 ;;
esac
