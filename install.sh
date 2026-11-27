#!/bin/sh
# Sprinkleton installer for Linux (no sudo needed).
#
#   ./install.sh               install (uses the game next to this script, or downloads the latest release)
#   ./install.sh --uninstall   remove the game (your saves are kept)
#
# One-line install:
#   curl -fsSL https://raw.githubusercontent.com/Preston123451/Sprinkleton/main/install.sh | sh
set -eu

REPO="Preston123451/Sprinkleton"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
GAME_DIR="$DATA/sprinkleton"
APP_FILE="$DATA/applications/sprinkleton.desktop"
ICON_FILE="$DATA/icons/hicolor/256x256/apps/sprinkleton.png"
BIN_LINK="$HOME/.local/bin/sprinkleton"
SAVES="$DATA/godot/app_userdata/Sprinkleton"

say() { printf '%s\n' "$*"; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

refresh_menu() {
	command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$DATA/applications" >/dev/null 2>&1 || true
	command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t "$DATA/icons/hicolor" >/dev/null 2>&1 || true
}

if [ "${1:-}" = "--uninstall" ]; then
	rm -rf "$GAME_DIR"
	rm -f "$APP_FILE" "$ICON_FILE"
	[ -L "$BIN_LINK" ] && rm -f "$BIN_LINK"
	refresh_menu
	say "Sprinkleton was uninstalled."
	say "Your saves are still in $SAVES (delete that folder to remove them too)."
	exit 0
fi

[ "$(uname -s)" = "Linux" ] || die "this installer is for Linux. On Windows, just unzip and run Sprinkleton.exe."
case "$(uname -m)" in
	x86_64|amd64) ;;
	*) die "Sprinkleton's Linux build needs a 64-bit Intel/AMD (x86_64) computer." ;;
esac

# Find the game: next to this script (extracted release), or download the latest release.
SRC=""
TMP=""
HERE=""
if [ -f "$0" ]; then
	HERE=$(cd "$(dirname "$0")" && pwd)
fi
if [ -n "$HERE" ] && [ -f "$HERE/Sprinkleton.x86_64" ]; then
	SRC="$HERE"
else
	say "Downloading the latest Sprinkleton release..."
	TMP=$(mktemp -d)
	trap 'rm -rf "$TMP"' EXIT
	URL=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
		| grep -o '"browser_download_url": *"[^"]*Linux\.tar\.gz"' | head -n 1 | sed 's/.*"\(http[^"]*\)"/\1/')
	[ -n "$URL" ] || die "couldn't find a Linux download on https://github.com/$REPO/releases"
	curl -fL --progress-bar -o "$TMP/game.tar.gz" "$URL" || die "download failed"
	tar xzf "$TMP/game.tar.gz" -C "$TMP" || die "couldn't extract the download"
	SRC=$(dirname "$(find "$TMP" -name Sprinkleton.x86_64 | head -n 1)")
	[ -f "$SRC/Sprinkleton.x86_64" ] || die "the download didn't contain the game"
fi

say "Installing Sprinkleton to $GAME_DIR ..."
mkdir -p "$GAME_DIR" "$DATA/applications" "$(dirname "$ICON_FILE")" "$HOME/.local/bin"
cp "$SRC/Sprinkleton.x86_64" "$GAME_DIR/Sprinkleton.x86_64"
chmod +x "$GAME_DIR/Sprinkleton.x86_64"
[ -f "$SRC/HOW_TO_PLAY.txt" ] && cp "$SRC/HOW_TO_PLAY.txt" "$GAME_DIR/"
if [ -f "$SRC/icon.png" ]; then
	cp "$SRC/icon.png" "$ICON_FILE"
	cp "$SRC/icon.png" "$GAME_DIR/icon.png"
fi
if [ -n "$HERE" ] && [ -f "$HERE/install.sh" ]; then
	cp "$HERE/install.sh" "$GAME_DIR/install.sh"
else
	curl -fsSL -o "$GAME_DIR/install.sh" "https://raw.githubusercontent.com/$REPO/main/install.sh" 2>/dev/null || true
fi
[ -f "$GAME_DIR/install.sh" ] && chmod +x "$GAME_DIR/install.sh"

cat > "$APP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=Sprinkleton
Comment=Lost in a candy city. Survive the Candy Rumble!
Exec="$GAME_DIR/Sprinkleton.x86_64"
Path=$GAME_DIR
Icon=sprinkleton
Categories=Game;RolePlaying;
Keywords=candy;rpg;kart;
Terminal=false
StartupWMClass=Sprinkleton
EOF

ln -sf "$GAME_DIR/Sprinkleton.x86_64" "$BIN_LINK"
refresh_menu

say ""
say "Done! Sprinkleton is installed."
say "  - Find it in your app menu (Games), or"
say "  - run: sprinkleton   (if ~/.local/bin is in your PATH)"
say "To uninstall later: sh $GAME_DIR/install.sh --uninstall"
