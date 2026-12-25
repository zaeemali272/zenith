#!/usr/bin/env bash
# Pull upstream changes without losing your machine's configuration.
#
#   ./update.sh            fetch, merge, show what changed
#   ./update.sh --rebuild  the above, then nixos-rebuild switch
#   ./update.sh --check    show what an update would bring, change nothing
#
# Your identity (vars.nix) and your host directory are protected by a
# merge=ours rule in .gitattributes, so an update can never overwrite them.
# Anything else merges normally.
set -uo pipefail

cd "$(dirname "$(readlink -f "$0")")" || exit 1

BLUE=$'\033[1;34m'; GREEN=$'\033[1;32m'; RED=$'\033[1;31m'; YELLOW=$'\033[1;33m'; OFF=$'\033[0m'
step() { printf '%s==>%s %s\n' "$BLUE" "$OFF" "$*"; }
ok()   { printf '%s  ok%s %s\n' "$GREEN" "$OFF" "$*"; }
warn() { printf '%s  !!%s %s\n' "$YELLOW" "$OFF" "$*"; }
die()  { printf '%s error%s %s\n' "$RED" "$OFF" "$*" >&2; exit 1; }

MODE="${1:-}"

command -v git >/dev/null || die "git is not installed"
git rev-parse --git-dir >/dev/null 2>&1 || die "this is not a git repository"

# The driver that makes merge=ours work. `true` is the whole implementation:
# it exits 0 having done nothing, leaving the local file in place.
git config merge.ours.driver true

# Where updates come from: an explicit upstream if you forked, otherwise origin.
REMOTE="origin"
git remote get-url upstream >/dev/null 2>&1 && REMOTE="upstream"
# Updates always track main. Following the checked-out branch broke updates
# for checkouts sitting on a branch that no longer exists on the remote
# (fetch failed with "couldn't find remote ref"), so the branch is fixed.
BRANCH="main"
step "updating from $REMOTE/$BRANCH"

git fetch --quiet "$REMOTE" "$BRANCH" || die "could not reach $REMOTE"

BEHIND="$(git rev-list --count "HEAD..$REMOTE/$BRANCH" 2>/dev/null || echo 0)"
if [ "$BEHIND" = "0" ]; then
    ok "already up to date"
else
    step "$BEHIND new commit(s):"
    git --no-pager log --oneline --no-decorate "HEAD..$REMOTE/$BRANCH" | head -15 | sed 's/^/     /'
fi

if [ "$MODE" = "--check" ]; then
    if [ "$BEHIND" != "0" ]; then
        step "files an update would touch:"
        git --no-pager diff --name-only "HEAD..$REMOTE/$BRANCH" | sed 's/^/     /'
    fi
    for sibling in zenith-shell zenith-cli; do
        sib_dir="../$sibling"
        if [ -d "$sib_dir/.git" ]; then
            # Sibling checkouts track main too (see BRANCH above).
            sib_branch="main"
            if git -C "$sib_dir" fetch --quiet origin "$sib_branch" 2>/dev/null; then
                sib_behind="$(git -C "$sib_dir" rev-list --count "HEAD..origin/$sib_branch" 2>/dev/null || echo 0)"
                if [ "$sib_behind" = "0" ]; then
                    ok "$sibling ($sib_branch) already up to date"
                else
                    step "$sibling ($sib_branch): $sib_behind new commit(s)"
                fi
            fi
        fi
    done
    exit 0
fi

# Uncommitted work is committed first so the merge has something to protect.
# Nothing is ever discarded.
if [ -n "$(git status --porcelain)" ]; then
    step "saving your local changes"
    git add -A
    git commit -q -m "local: machine configuration" || true
    ok "committed"
fi

if [ "$BEHIND" != "0" ]; then
    step "merging"
    if git merge --no-edit "$REMOTE/$BRANCH" >/dev/null 2>&1; then
        ok "merged, your machine files untouched"
    else
        # Auto-resolve flake.lock conflicts in favour of upstream (re-locked below anyway)
        if git diff --name-only --diff-filter=U | grep -qx 'flake.lock'; then
            git checkout --theirs flake.lock >/dev/null 2>&1 || true
            git add flake.lock >/dev/null 2>&1 || true
        fi
        CONFLICTS="$(git diff --name-only --diff-filter=U)"
        if [ -z "$CONFLICTS" ]; then
            git commit --no-edit -q >/dev/null 2>&1 || true
            ok "merged, your machine files untouched"
        else
            warn "conflicts that need you:"
            printf '%s\n' "$CONFLICTS" | sed 's/^/     /'
            echo
            echo "  Resolve them, then:  git add <files> && git commit"
            echo "  Or abandon this update:  git merge --abort"
            exit 1
        fi
    fi
fi

step "updating zenith-shell and hyprland-dots flake inputs"
nix flake update zenith-shell hyprland-dots 2>/dev/null || true
ok "flake inputs updated"

# Clone or pull sibling checkouts (zenith-shell, zenith-cli) in ~/zenith
ZENITH_PARENT="$(cd .. && pwd)"
for sibling in zenith-shell zenith-cli; do
    sib_dir="$ZENITH_PARENT/$sibling"
    sib_url="https://github.com/zaeemali272/$sibling.git"
    if [ ! -d "$sib_dir/.git" ]; then
        step "cloning $sibling into $sib_dir"
        rm -rf "$sib_dir" 2>/dev/null || true
        if git clone --recurse-submodules "$sib_url" "$sib_dir" >/dev/null 2>&1; then
            ok "$sibling cloned"
        else
            warn "could not clone $sibling automatically"
        fi
    else
        # Sibling checkouts track main too (see BRANCH above).
        sib_branch="main"
        step "updating $sibling ($sib_branch)"
        if git -C "$sib_dir" pull --rebase --autostash origin "$sib_branch" >/dev/null 2>&1; then
            git -C "$sib_dir" submodule update --init --recursive >/dev/null 2>&1 || true
            ok "$sibling updated"
        else
            warn "could not update $sibling automatically"
        fi
    fi
done

if [ -d "$ZENITH_PARENT/zenith-shell" ]; then
    find "$ZENITH_PARENT/zenith-shell" -type f \( -name "*.sh" -o -name "*.py" \) -exec chmod +x {} + 2>/dev/null || true
    mkdir -p "$HOME/.config"
    if [ ! -L "$HOME/.config/quickshell" ] && [ -e "$HOME/.config/quickshell" ]; then
        rm -rf "$HOME/.config/quickshell"
    fi
    ln -sfn "$ZENITH_PARENT/zenith-shell" "$HOME/.config/quickshell"
fi

if [ -x "$ZENITH_PARENT/zenith-cli/bin/zenith" ]; then
    mkdir -p "$HOME/.local/bin"
    ln -sfn "$ZENITH_PARENT/zenith-cli/bin/zenith" "$HOME/.local/bin/zenith"
fi

[ "$MODE" = "--rebuild" ] || [ "$BEHIND" != "0" ] || true
if [ "$MODE" != "--rebuild" ]; then
    echo
    ok "updated (run 'zenith rebuild' or './update.sh --rebuild' to apply NixOS changes)"
    exit 0
fi

step "checking the configuration still evaluates"
HOST="$(hostname)"
if [ ! -d "hosts/$HOST" ]; then
    warn "no hosts/$HOST directory"
    echo "     Create one before rebuilding:"
    echo "       mkdir -p hosts/$HOST"
    echo "       sudo nixos-generate-config --show-hardware-config > hosts/$HOST/hardware-configuration.nix"
    echo "       cp hosts/desktop/default.nix hosts/$HOST/default.nix"
    exit 1
fi

if nix eval --raw ".#nixosConfigurations.$HOST.config.networking.hostName" >/dev/null 2>&1; then
    ok "hosts/$HOST evaluates"
else
    die "hosts/$HOST does not evaluate -- not rebuilding. Run:
       nix eval .#nixosConfigurations.$HOST.config.networking.hostName"
fi

if [ "$MODE" = "--rebuild" ]; then
    # nh when it is there -- it prints a readable diff of what actually changed
    # and elevates itself. Plain nixos-rebuild otherwise, so this works on a
    # machine that has not enabled nh.
    if command -v nh >/dev/null 2>&1; then
        step "rebuilding via nh"
        nh os switch ".#$HOST"
    else
        step "rebuilding (sudo)"
        sudo nixos-rebuild switch --flake ".#$HOST"
    fi
else
    echo
    if command -v zenith >/dev/null 2>&1; then
        ok "ready. To apply:  zenith update --rebuild"
    else
        ok "ready. To apply:  sudo nixos-rebuild switch --flake .#$HOST"
    fi
fi
