#!/usr/bin/env bash
# =============================================================================
#  setup-friend.sh — Pre-filled one-shot Zenith setup
#  Run on the FRIEND's NixOS machine:
#    bash <(curl -sSL https://raw.githubusercontent.com/zaeemali272/zenith/main/setup-friend.sh)
# =============================================================================
set -euo pipefail

# ── Friend's details (pre-filled) ────────────────────────────────────────────
USER_NAME="zain"
FULL_NAME="zain"
EMAIL="zulabidin126@gmail.com"
HOST_NAME="nixos"
GPU="amd"
TZ="Asia/Karachi"
BT="true"

# ── Repo URLs ─────────────────────────────────────────────────────────────────
ZENITH_REPO="https://github.com/zaeemali272/zenith.git"
CLI_REPO="https://github.com/zaeemali272/zenith-cli.git"
SHELL_REPO="https://github.com/zaeemali272/zenith-shell.git"

ZENITH_DIR="$HOME/zenith/zenith"
CLI_DIR="$HOME/zenith/zenith-cli"
SHELL_DIR="$HOME/zenith/zenith-shell"

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info() { echo -e "${CYAN}==> $*${NC}"; }
ok()   { echo -e "${GREEN} ✓  $*${NC}"; }
warn() { echo -e "${YELLOW}(!!) $*${NC}"; }
die()  { echo -e "${RED}[ERROR] $*${NC}" >&2; exit 1; }

echo ""
echo -e "${CYAN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║        Zenith NixOS Setup — Friend          ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════╝${NC}"
echo ""
echo "  user=$USER_NAME | hostname=$HOST_NAME | gpu=$GPU | tz=$TZ"
echo ""

# ─────────────────────────────────────────────────────────────────────────────
# STEP 1 — Backup old repo (if any)
# ─────────────────────────────────────────────────────────────────────────────
info "[1/5] Checking for old zenith-nixos repo..."
BAK_VARS="$HOME/vars.nix.bak"
BAK_HOSTS="$HOME/hosts.bak"

for OLD in "$HOME/zenith-nixos" "$HOME/nixos-config" "$HOME/nixos" "$HOME/dotfiles"; do
    if [[ -d "$OLD" ]]; then
        warn "Found old repo at $OLD — backing up..."
        [[ -f "$OLD/vars.nix" ]] && cp "$OLD/vars.nix"   "$BAK_VARS"  && ok "vars.nix → $BAK_VARS"
        [[ -d "$OLD/hosts"   ]] && cp -r "$OLD/hosts"    "$BAK_HOSTS" && ok "hosts/   → $BAK_HOSTS"
        break
    fi
done

# ─────────────────────────────────────────────────────────────────────────────
# STEP 2 — Clone repos
# ─────────────────────────────────────────────────────────────────────────────
info "[2/5] Cloning repositories..."
mkdir -p "$HOME/zenith"

clone_or_pull() {
    local url="$1" dest="$2"
    if [[ -d "$dest/.git" ]]; then
        warn "$(basename "$dest") exists — pulling latest..."
        git -C "$dest" pull --ff-only
    else
        git clone "$url" "$dest"
    fi
    ok "$(basename "$dest") ready."
}

clone_or_pull "$ZENITH_REPO" "$ZENITH_DIR"
clone_or_pull "$CLI_REPO"    "$CLI_DIR"
clone_or_pull "$SHELL_REPO"  "$SHELL_DIR"

# ─────────────────────────────────────────────────────────────────────────────
# STEP 3 — Write vars.nix and host config
# ─────────────────────────────────────────────────────────────────────────────
info "[3/5] Writing vars.nix and host config..."
cd "$ZENITH_DIR"

HOST_DIR="hosts/$HOST_NAME"
mkdir -p "$HOST_DIR"

# hardware-configuration.nix
HW_DEST="$HOST_DIR/hardware-configuration.nix"
if [[ -f "$BAK_HOSTS/$HOST_NAME/hardware-configuration.nix" ]]; then
    cp "$BAK_HOSTS/$HOST_NAME/hardware-configuration.nix" "$HW_DEST"
    ok "hardware-configuration.nix restored from backup."
elif [[ -f "/etc/nixos/hardware-configuration.nix" ]]; then
    cp /etc/nixos/hardware-configuration.nix "$HW_DEST"
    ok "hardware-configuration.nix copied from /etc/nixos."
else
    warn "No hardware-configuration.nix found!"
    warn "Add it manually: $HW_DEST"
fi

# default.nix (copy from nixos template if this host doesn't have one)
DEFAULT_DEST="$HOST_DIR/default.nix"
if [[ ! -f "$DEFAULT_DEST" && -f "hosts/nixos/default.nix" ]]; then
    cp "hosts/nixos/default.nix" "$DEFAULT_DEST"
    ok "default.nix created from nixos template."
fi

# Write vars.nix
cat > vars.nix <<VARS
{
  user         = "${USER_NAME}";
  fullName     = "${FULL_NAME}";
  email        = "${EMAIL}";
  hostname     = "${HOST_NAME}";

  # Where this repository lives on disk.
  configDir    = "/home/${USER_NAME}/zenith/zenith";

  timeZone     = "${TZ}";
  locale       = "en_US.UTF-8";
  keyboardLayout = "us";

  gpu          = "${GPU}";   # Options: "intel", "amd", "nvidia"
  hasBluetooth = ${BT};

  monitors = [
    ", preferred, auto, 1"
  ];
}
VARS
ok "vars.nix written."

# ─────────────────────────────────────────────────────────────────────────────
# STEP 4 — Symlinks
# ─────────────────────────────────────────────────────────────────────────────
info "[4/5] Setting up symlinks..."

CONFIG_DIR="$HOME/.config"
LOCAL_BIN="$HOME/.local/bin"
mkdir -p "$CONFIG_DIR" "$LOCAL_BIN"

# ~/.config/quickshell
QS_LINK="$CONFIG_DIR/quickshell"
if [[ ! -e "$QS_LINK" && ! -L "$QS_LINK" ]]; then
    ln -s "$SHELL_DIR" "$QS_LINK"
    ok "~/.config/quickshell → $SHELL_DIR"
else
    warn "~/.config/quickshell already exists (skipping)."
fi

# ~/.config/hypr
HYPR_SRC="$ZENITH_DIR/dots/hypr"
HYPR_LINK="$CONFIG_DIR/hypr"
if [[ -d "$HYPR_SRC" && ! -e "$HYPR_LINK" && ! -L "$HYPR_LINK" ]]; then
    ln -s "$HYPR_SRC" "$HYPR_LINK"
    ok "~/.config/hypr → $HYPR_SRC"
elif [[ -e "$HYPR_LINK" ]]; then
    warn "~/.config/hypr already exists (skipping)."
fi

# ~/.local/bin/zenith
CLI_BIN="$CLI_DIR/bin/zenith"
ZENITH_LINK="$LOCAL_BIN/zenith"
if [[ -f "$CLI_BIN" ]]; then
    chmod +x "$CLI_BIN"
    ln -sf "$CLI_BIN" "$ZENITH_LINK"
    ok "~/.local/bin/zenith → $CLI_BIN"
fi

# ─────────────────────────────────────────────────────────────────────────────
# STEP 5 — NixOS rebuild
# ─────────────────────────────────────────────────────────────────────────────
info "[5/5] Running NixOS rebuild..."
echo ""
echo "  $ sudo nixos-rebuild switch --flake $ZENITH_DIR#$HOST_NAME"
echo ""
sudo nixos-rebuild switch --flake "$ZENITH_DIR#$HOST_NAME"
ok "NixOS rebuilt successfully!"

# ─────────────────────────────────────────────────────────────────────────────
# zenith doctor
# ─────────────────────────────────────────────────────────────────────────────
echo ""
info "Running zenith doctor..."
if command -v zenith &>/dev/null; then
    zenith doctor
else
    "$ZENITH_LINK" doctor 2>/dev/null || warn "zenith not in PATH yet — run: zenith doctor  (after re-login)"
fi

# ─────────────────────────────────────────────────────────────────────────────
# Cleanup prompt
# ─────────────────────────────────────────────────────────────────────────────
echo ""
for OLD in "$HOME/zenith-nixos" "$HOME/nixos-config" "$HOME/nixos"; do
    if [[ -d "$OLD" ]]; then
        read -rp "  Delete old repo $OLD? (y/N): " DO_CLEAN
        [[ "${DO_CLEAN,,}" == "y" ]] && rm -rf "$OLD" && ok "Removed $OLD"
        break
    fi
done
[[ -f "$BAK_VARS"   ]] && rm -f "$BAK_VARS"  && ok "Removed $BAK_VARS"
[[ -d "$BAK_HOSTS"  ]] && rm -rf "$BAK_HOSTS" && ok "Removed $BAK_HOSTS"

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║         All Done! Zenith is ready.          ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""
echo "  Commands:"
echo "    zenith update    — pull updates + rebuild"
echo "    zenith rebuild   — rebuild config"
echo "    zenith doctor    — check system health"
echo ""
