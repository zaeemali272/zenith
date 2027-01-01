#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zenith-cli"
BIN_DIR="$HOME/.local/bin"

echo "📦 Installing zenith-cli..."
if ! command -v git &>/dev/null; then
    echo "❌ git is required to install zenith-cli."
    exit 1
fi

if [ -d "$INSTALL_DIR/.git" ]; then
    git -C "$INSTALL_DIR" pull --ff-only
else
    mkdir -p "$(dirname "$INSTALL_DIR")"
    git clone https://github.com/zaeemali272/zenith-cli.git "$INSTALL_DIR"
fi

mkdir -p "$BIN_DIR"
ln -sfn "$INSTALL_DIR/bin/zenith" "$BIN_DIR/zenith"
chmod +x "$INSTALL_DIR/bin/zenith"

echo "✅ zenith-cli installed to $BIN_DIR/zenith."
