local vars = require("variables")
local fn   = require("utils.functions")

-- Start `cmd` unless a process matching `pattern` (pgrep -f) already runs.
-- The NixOS config starts some of these as user services (hyprpolkitagent),
-- and a crashed-and-restarted compositor inherits the rest; without the
-- guard every login stacked a second copy of each daemon.
local function start_once(pattern, cmd)
    hl.exec_cmd("pgrep -f '" .. pattern .. "' >/dev/null 2>&1 || " .. cmd)
end

-- Runs once, when the compositor comes up. `hyprctl reload` does not re-run it.
hl.on("hyprland.start", function()
    -- Session environment, systemd target and desktop portals (screen sharing)
    hl.exec_cmd("dbus-update-activation-environment --all --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")

    -- Start the shell immediately on login
    start_once("(^|/)(\\.?)(quickshell|caelestia-shell)(-wra)?( |$)", "zenith shell start")
    -- Optional: uncomment below to lock immediately on login instead of landing straight on desktop
    -- hl.exec_cmd([[for _ in $(seq 1 150); do if hyprctl globalshortcuts 2>/dev/null | grep -E -q '(zenith|caelestia|quickshell):lock'; then active="$(cat ~/.config/zenith/active-shell 2>/dev/null || echo zenith)"; if [ "$active" = "caelestia" ]; then hyprctl dispatch global caelestia:lock; elif [ "$active" = "end-4" ]; then hyprctl dispatch global quickshell:lock; else hyprctl dispatch global zenith:lock || quickshell ipc --any-display call zenith:lock lock; fi; break; fi; sleep 0.02; done]])

    hl.exec_cmd("systemctl --user start hyprland-session.target")

    -- Keyring and auth
    hl.exec_cmd("command -v gnome-keyring-daemon >/dev/null && gnome-keyring-daemon --start --components=secrets")
    start_once("polkit-?(gnome|kde)?-?(agent|authentication)", "hyprpolkitagent || /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 || polkit-kde-authentication-agent-1")

    -- Wallpaper daemon. `awww query` succeeds only when a daemon already
    -- answers on the socket; starting a second one makes it abort with a Rust
    -- panic, which is what used to fill the shell log.
    hl.exec_cmd("awww query >/dev/null 2>&1 || awww-daemon")
    hl.exec_cmd("awww restore >/dev/null 2>&1 || (sleep 0.15 && awww restore)")
    -- If nothing was restored and the screen is still plain black, fall back
    -- to the path recorded by the shell, then to the first image in
    -- ~/Pictures/Wallpapers, so a fresh login never stays black.
    hl.exec_cmd([[sleep 0.5; if awww query 2>/dev/null | grep -q 'currently displaying: color:'; then w="$(cat "$HOME/.config/current_wallpaper.txt" 2>/dev/null)"; if [ -z "$w" ] || [ ! -f "$w" ]; then w="$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | head -n1)"; fi; if [ -n "$w" ] && [ -f "$w" ]; then awww img --resize=crop "$w" >/dev/null 2>&1 && printf '%s\n' "$w" > "$HOME/.config/current_wallpaper.txt"; fi; fi]])

    -- Clipboard: keep the last selection alive after its source window
    -- closes, and record history for the shell's clipboard panel.
    start_once("^wl-clip-persist", "wl-clip-persist --clipboard both")
    start_once("^wl-paste --type text", "wl-paste --type text --watch cliphist store")
    start_once("^wl-paste --type image", "wl-paste --type image --watch cliphist store")

    -- Night light (hyprsunset for Hyprland CTM control, fallback to gammastep)
    start_once("(^|/)hyprsunset", "hyprsunset --identity || gammastep")

    -- Forward bluetooth media buttons to MPRIS
    start_once("^mpris-proxy", "mpris-proxy")

    -- NectarLink phone integration (start minimized in tray)
    start_once("^nectarlink-desktop", "nectarlink-desktop --minimized")

    hl.exec_cmd("hyprctl setcursor " .. vars.cursorTheme .. " " .. vars.cursorSize)
end)

-- Picture-in-picture windows: float, shrink to a corner, keep aspect ratio
local function apply_resizer_rules(win)
    fn.resizer(win, "Picture[- ]in[- ][Pp]icture", 0, 0, fn.move_actions(win) or {}, false)
end

hl.on("window.title", apply_resizer_rules)
hl.on("window.open", apply_resizer_rules)
