{ pkgs, vars, inputs, ... }:

let
  end4QmlPath = "${pkgs.kdePackages.kirigami.unwrapped}/lib/qt-6/qml:${pkgs.kdePackages.syntax-highlighting}/lib/qt-6/qml:${pkgs.kdePackages.qtpositioning}/lib/qt-6/qml:${pkgs.kdePackages.qt5compat}/lib/qt-6/qml:${pkgs.kdePackages.qtmultimedia}/lib/qt-6/qml:${pkgs.kdePackages.qtsvg}/lib/qt-6/qml:/etc/profiles/per-user/$USER/lib/qt-6/qml";

  checkScript = pkgs.writeText "zenith-check.py" ''
    import os
    import re
    import shutil
    import subprocess
    import sys
    import textwrap
    import time
    from pathlib import Path

    ANSI_RE = re.compile(r"\x1b\[[0-9;]*m")
    RESET = "\033[0m"
    BOLD = "\033[1m"
    DIM = "\033[2m"
    BORDER = "\033[38;5;67m"
    TITLE = "\033[1;38;5;117m"
    GREEN = "\033[38;5;114m"
    YELLOW = "\033[38;5;221m"
    RED = "\033[38;5;203m"
    CYAN = "\033[38;5;81m"
    GRAY = "\033[38;5;244m"

    WIDTH = max(86, min(116, shutil.get_terminal_size((100, 30)).columns))
    INNER = WIDTH - 4


    def vis_len(s: str) -> int:
        return len(ANSI_RE.sub("", s))


    def trunc_vis(s: str, max_len: int) -> str:
        if vis_len(s) <= max_len:
            return s
        out = []
        count = 0
        i = 0
        while i < len(s) and count < max_len - 1:
            if s[i] == "\x1b":
                m = ANSI_RE.match(s, i)
                if m:
                    out.append(m.group(0))
                    i = m.end()
                    continue
            out.append(s[i])
            count += 1
            i += 1
        out.append("…" + RESET)
        return "".join(out)


    def box(title: str, lines: list[str]) -> None:
        t = f" {TITLE}{title}{RESET} "
        t_len = vis_len(t)
        top_fill = max(1, WIDTH - 3 - t_len)
        print(f"{BORDER}╭─{RESET}{t}{BORDER}{'─' * top_fill}╮{RESET}")
        for line in lines:
            clipped = trunc_vis(line, INNER)
            pad = max(0, INNER - vis_len(clipped))
            print(f"{BORDER}│{RESET} {clipped}{' ' * pad} {BORDER}│{RESET}")
        print(f"{BORDER}╰{'─' * (WIDTH - 2)}╯{RESET}")


    def bar(pct: float, width: int = 16) -> str:
        pct = max(0.0, min(100.0, pct))
        filled = int(round(pct / 100.0 * width))
        color = GREEN if pct < 65 else (YELLOW if pct < 85 else RED)
        return f"{color}{'█' * filled}{GRAY}{'░' * (width - filled)}{RESET}"


    def fmt_sz(sz: int | float) -> str:
        if sz >= 1024 ** 3:
            return f"{sz / (1024 ** 3):.2f} GiB"
        if sz >= 1024 ** 2:
            return f"{sz / (1024 ** 2):.1f} MiB"
        if sz >= 1024:
            return f"{sz / 1024:.1f} KiB"
        return f"{int(sz)} B"


    def run(cmd: list[str]) -> str:
        res = subprocess.run(cmd, capture_output=True, text=True, check=False)
        return res.stdout.strip()


    def main() -> None:
        no_clean = "--no-clean" in sys.argv or "--dry-run" in sys.argv
        home = Path.home()
        host = os.uname().nodename
        kernel = os.uname().release

        # System stats
        uptime_s = 0.0
        try:
            uptime_s = float(Path("/proc/uptime").read_text().split()[0])
        except Exception:
            pass
        uh, rem = divmod(int(uptime_s), 3600)
        um = rem // 60
        load1 = os.getloadavg()[0] if hasattr(os, "getloadavg") else 0.0

        mem_total = mem_avail = 1
        try:
            for line in Path("/proc/meminfo").read_text().splitlines():
                if line.startswith("MemTotal:"):
                    mem_total = int(line.split()[1]) * 1024
                elif line.startswith("MemAvailable:"):
                    mem_avail = int(line.split()[1]) * 1024
        except Exception:
            pass
        mem_used = max(0, mem_total - mem_avail)
        mem_pct = (mem_used / mem_total) * 100.0 if mem_total else 0.0

        du_disk = shutil.disk_usage("/nix/store")
        disk_pct = (du_disk.used / du_disk.total) * 100.0 if du_disk.total else 0.0

        cur_sys = os.path.realpath("/run/current-system") if Path("/run/current-system").exists() else "unknown"
        sys_name = Path(cur_sys).name.split("-", 1)[-1] if cur_sys != "unknown" else "unknown"

        print()
        box(
            f"zenith check · {host} · {time.strftime('%Y-%m-%d %H:%M')}",
            [
                f"{CYAN}System:{RESET} {sys_name}   {CYAN}Kernel:{RESET} {kernel}   {CYAN}Uptime:{RESET} {uh}h {um}m   {CYAN}Load:{RESET} {load1:.2f}",
                f"{CYAN}Memory:{RESET} {bar(mem_pct, 18)} {mem_pct:4.1f}% ({fmt_sz(mem_used)} / {fmt_sz(mem_total)})",
                f"{CYAN}Disk  :{RESET} {bar(disk_pct, 18)} {disk_pct:4.1f}% ({fmt_sz(du_disk.used)} / {fmt_sz(du_disk.total)}, {fmt_sz(du_disk.free)} free)",
            ],
        )

        # Nix store & sizing
        all_out = run(["nix", "path-info", "--all", "-s"])
        cur_out = run(["nix", "path-info", "-rs", "/run/current-system"])
        all_entries: list[tuple[int, str]] = []
        for line in all_out.splitlines():
            p = line.split()
            if len(p) >= 2 and p[1].isdigit():
                all_entries.append((int(p[1]), p[0]))
        cur_paths: set[str] = set()
        cur_bytes = 0
        for line in cur_out.splitlines():
            p = line.split()
            if len(p) >= 2 and p[1].isdigit():
                cur_paths.add(p[0])
                cur_bytes += int(p[1])

        all_bytes = sum(sz for sz, _ in all_entries)
        extra_bytes = max(0, all_bytes - cur_bytes)
        extra_count = max(0, len(all_entries) - len(cur_paths))
        act_pct = (cur_bytes / all_bytes * 100.0) if all_bytes else 0.0

        sys_gens = len(list(Path("/nix/var/nix/profiles").glob("system-*-link"))) if Path("/nix/var/nix/profiles").is_dir() else 0
        auto_roots = len(list(Path("/nix/var/nix/gcroots/auto").iterdir())) if Path("/nix/var/nix/gcroots/auto").is_dir() else 0

        home_dirs = [str(home / d) for d in [".local/share", ".config", ".gemini", ".zen", ".cache", ".cargo", ".npm"] if (home / d).exists()]
        home_rows: list[tuple[int, str]] = []
        if home_dirs:
            for line in run(["du", "-sb", *home_dirs]).splitlines():
                parts = line.split(None, 1)
                if len(parts) == 2 and parts[0].isdigit():
                    home_rows.append((int(parts[0]), parts[1]))
            home_rows.sort(reverse=True)

        clean_badge = f"{YELLOW}skipped (--no-clean){RESET}" if no_clean else f"{GREEN}completed{RESET}"
        store_lines = [
            f"{CYAN}Cleanup:{RESET} {clean_badge}   {CYAN}GC Roots:{RESET} {sys_gens} system gens, {auto_roots} auto roots (result/.direnv)",
            f"{CYAN}Store  :{RESET} {fmt_sz(all_bytes)} total NAR ({len(all_entries)} paths)  │  {GREEN}{fmt_sz(cur_bytes)}{RESET} active ({len(cur_paths)})  │  {YELLOW}{fmt_sz(extra_bytes)}{RESET} non-active ({extra_count})",
            f"{CYAN}Active :{RESET} {bar(act_pct, 22)} {act_pct:4.1f}% of store NAR is in /run/current-system",
            f"{GRAY}{'─' * INNER}{RESET}",
            f"{BOLD}Home directories:{RESET}",
        ]
        max_h = home_rows[0][0] if home_rows else 1
        for sz, dpath in home_rows[:6]:
            pct = (sz / max_h * 100.0) if max_h else 0.0
            short_p = dpath.replace(str(home), "~")
            store_lines.append(f"  {short_p:<16} {bar(pct, 16)} {fmt_sz(sz):>10}")
        box("Storage & Nix Store Summary", store_lines)

        # Boot time, systemd & journal logs
        sa_time = run(["systemd-analyze"])
        sa_blame = run(["systemd-analyze", "blame"]).splitlines()[:5]
        sys_failed = [l for l in run(["systemctl", "--failed", "--no-legend"]).splitlines() if l.strip()]
        usr_failed = [l for l in run(["systemctl", "--user", "--failed", "--no-legend"]).splitlines() if l.strip()]
        j_usage = run(["journalctl", "--disk-usage"])
        j_errs_raw = run(["journalctl", "-p", "err", "-b", "--no-pager", "-o", "cat"]).splitlines()

        seen_errs: dict[str, int] = {}
        for e in j_errs_raw:
            key = e.strip()
            if key:
                seen_errs[key] = seen_errs.get(key, 0) + 1
        top_errs = sorted(seen_errs.items(), key=lambda kv: kv[1], reverse=True)[:3]

        sa_line = sa_time.splitlines()[0] if sa_time else "unavailable"
        sa_line = sa_line.replace("Startup finished in ", "")
        failed_tot = len(sys_failed) + len(usr_failed)
        fail_str = f"{GREEN}0 failed{RESET}" if failed_tot == 0 else f"{RED}{failed_tot} failed{RESET}"
        err_str = f"{GREEN}0 errors{RESET}" if not j_errs_raw else f"{YELLOW}{len(j_errs_raw)} errors ({len(seen_errs)} unique){RESET}"

        j_str = j_usage.replace("Archived and active journals take up ", "").rstrip(".")
        boot_lines = [
            f"{CYAN}Boot   :{RESET} {sa_line}",
            f"{CYAN}Units  :{RESET} {fail_str}   {CYAN}Journal:{RESET} {j_str}   {CYAN}Boot Logs:{RESET} {err_str}",
            f"{GRAY}{'─' * INNER}{RESET}",
            f"{BOLD}Slowest boot units:{RESET}",
        ]
        for b in sa_blame:
            boot_lines.append(f"  {GRAY}•{RESET} {b.strip()}")
        if top_errs:
            boot_lines.append(f"{BOLD}Top boot journal errors:{RESET}")
            for msg, cnt in top_errs:
                boot_lines.append(f"  {RED}[x{cnt}]{RESET} {msg}")
        box("Startup Time, Services & Logs", boot_lines)

        # Top 12 largest paths in /nix/store + why-depends
        all_entries.sort(reverse=True)
        top12 = all_entries[:12]
        max_pkg = top12[0][0] if top12 else 1
        pkg_lines: list[str] = []
        active_names: dict[str, tuple[int, str]] = {}
        for sz, path in all_entries:
            if path in cur_paths:
                nm = path.split("-", 1)[1] if "-" in path else path
                if nm not in active_names or sz > active_names[nm][0]:
                    active_names[nm] = (sz, path)

        for sz, path in top12:
            nm = path.split("-", 1)[1] if "-" in path else path
            pct = (sz / max_pkg * 100.0) if max_pkg else 0.0
            if path in cur_paths:
                badge = f"{GREEN}[ACTIVE]{RESET}"
                pkg_lines.append(f"{fmt_sz(sz):>10} {bar(pct, 10)} {badge} {nm}")
                why = run(["nix", "why-depends", "/run/current-system", path]).splitlines()
                hops = []
                for wl in why[1:5]:
                    idx = wl.find("/nix/store/")
                    if idx != -1:
                        seg = wl[idx + len("/nix/store/"):]
                        hops.append(seg.split("-", 1)[1] if "-" in seg else seg)
                if hops:
                    pkg_lines.append(f"             {GRAY}└─ via: {' -> '.join(hops)}{RESET}")
            else:
                badge = f"{YELLOW}[UNUSED]{RESET}"
                pkg_lines.append(f"{fmt_sz(sz):>10} {bar(pct, 10)} {badge} {nm} {GRAY}(old gen / dead){RESET}")
        box("Top 12 Largest Store Paths & Dependency Chains", pkg_lines)

        # Recommendations: bloat pull-ins, duplicates, usage-time, non-dependent
        recs: list[str] = []

        # 1) Known heavy pull-ins
        bloat_rules = [
            ("libguestfs-appliance", "Pulled by guestfs-tools/libguestfs; remove guestfs-tools if you don't inspect VM disk images."),
            ("all", "Tesseract OCR all-languages bundle (~1 GiB); use tesseract.override { enableLanguages = [ \"eng\" ]; }."),
            ("source", "Pulled by steam-run -> proton-ge-bin (~1.4 GiB); drop proton-ge-bin/steam-run if unused."),
            ("mbrola-voices", "Pulled by speech-dispatcher (~645 MiB); disable speechd if you don't use TTS/screen readers."),
            ("wine-wow64", "Wine (~671 MiB); remove if you no longer run Windows apps directly."),
            ("rustc", "Pulled by rustfmt/cargo in home-manager (~1.02 GiB); move to per-project devShells to slim base system."),
        ]
        for key, hint in bloat_rules:
            matches = [(nm, sz) for nm, (sz, _) in active_names.items() if nm == key or nm.startswith(key + "-")]
            if matches:
                nm, sz = max(matches, key=lambda x: x[1])
                recs.append(f"{RED}[BLOAT]{RESET}  {nm} ({fmt_sz(sz)}): {hint}")

        # 2) Multiple electron versions
        electrons = [(nm, sz) for nm, (sz, _) in active_names.items() if nm.startswith("electron-unwrapped-")]
        if len(electrons) > 1:
            tot_e = sum(sz for _, sz in electrons)
            recs.append(f"{YELLOW}[DUPE]{RESET}   {len(electrons)} Electron runtimes active ({fmt_sz(tot_e)} total): {', '.join(n for n, _ in electrons)}")

        # 3) Overlapping browsers / editors
        browsers = [b for b in ["brave-origin", "google-chrome", "zen-browser-unwrapped", "firefox", "chromium", "thorium"] if any(n.startswith(b) for n in active_names)]
        if len(browsers) > 1:
            recs.append(f"{YELLOW}[DUPE]{RESET}   {len(browsers)} browsers in active closure: {', '.join(browsers)}")

        # 4) Usage-time check via ~/.config / ~/.local/share mtime + fish/zsh/bash history
        now = time.time()
        hist_text = ""
        for hp in [home / ".local/share/fish/fish_history", home / ".zsh_history", home / ".bash_history"]:
            if hp.exists():
                try:
                    hist_text += hp.read_text(errors="ignore")[-200000:]
                except Exception:
                    pass

        usage_checks = [
            ("brave", [home / ".config/BraveSoftware"]),
            ("google-chrome", [home / ".config/google-chrome"]),
            ("zen", [home / ".zen"]),
            ("zed-editor", [home / ".config/zed", home / ".local/share/zed"]),
            ("vesktop", [home / ".config/vesktop"]),
            ("wine", [home / ".wine"]),
            ("qemu", [home / ".config/libvirt", home / ".local/share/libvirt", home / ".local/share/gnome-boxes"]),
            ("obsidian", [home / ".config/obsidian"]),
        ]
        idle_apps: list[str] = []
        for app, dirs in usage_checks:
            if not any(app in n for n in active_names):
                continue
            mtimes = []
            for d in dirs:
                if d.exists():
                    try:
                        mtimes.append(d.stat().st_mtime)
                        for sub in d.iterdir():
                            mtimes.append(sub.stat().st_mtime)
                            if sub.is_dir():
                                for sub2 in sub.iterdir():
                                    if sub2.name in ("Default", "Local State", "History", "Cookies", "qemu"):
                                        mtimes.append(sub2.stat().st_mtime)
                    except Exception:
                        pass
            if not mtimes and app not in hist_text:
                idle_apps.append(f"{app} (no local state/history)")
            elif mtimes:
                days_idle = int((now - max(mtimes)) / 86400)
                if days_idle >= 14:
                    idle_apps.append(f"{app} (idle {days_idle}d)")
        if idle_apps:
            recs.append(f"{YELLOW}[USAGE]{RESET}  Low/no recent usage detected: {', '.join(idle_apps)}")

        # 5) Reclaimable store space & generations
        if sys_gens > 5 or extra_bytes > 512 * 1024 ** 2:
            recs.append(f"{CYAN}[CLEAN]{RESET}  {sys_gens} system gens & {fmt_sz(extra_bytes)} non-active paths -> run 'zenith gc 3' or 'zenith clean 3'")

        if not recs:
            recs.append(f"{GREEN}[OK]{RESET}     No obvious bloat, duplicates, or stale packages detected.")

        wrapped_recs: list[str] = []
        for r in recs:
            plain = ANSI_RE.sub("", r)
            if len(plain) <= INNER:
                wrapped_recs.append(r)
            else:
                prefix_end = r.find("  ", r.find(RESET))
                if prefix_end != -1:
                    head = r[:prefix_end + 2]
                    body = plain[len(ANSI_RE.sub("", head)):]
                    chunks = textwrap.wrap(body, width=max(30, INNER - 9))
                    wrapped_recs.append(head + chunks[0])
                    for c in chunks[1:]:
                        wrapped_recs.append("         " + c)
                else:
                    wrapped_recs.append(r)

        box("Package Audit & Recommendations", wrapped_recs)
        print()


    if __name__ == "__main__":
        main()
  '';

  zenith = pkgs.writeShellApplication {
    name = "zenith";
    runtimeInputs = with pkgs; [ git nix coreutils gnugrep gnused hostname findutils gawk procps python3 ];
    text = ''
      # One entry point for the things you actually do to this system.
      #
      # The config directory is found rather than assumed, so it works whether
      # the repo lives in ~/zenith/zenith-nixos, /etc/nixos or somewhere set by
      # $ZENITH_DIR.

      BLUE=$'\033[1;34m'; GREEN=$'\033[1;32m'; RED=$'\033[1;31m'; YELLOW=$'\033[1;33m'; BOLD=$'\033[1m'; GRAY=$'\033[38;5;242m'; OFF=$'\033[0m'
      _Z_START=$(date +%s)
      _Z_STEPS=0
      _Z_OKS=0
      _Z_WARNS=0
      _Z_FAILED=0
      _z_footer() {
        [ "$_Z_STEPS" -eq 0 ] && return 0
        [ "$_Z_FAILED" -ne 0 ] && return 0
        local elapsed=$(($(date +%s) - _Z_START))
        local warn_str=""
        [ "$_Z_WARNS" -gt 0 ] && warn_str=" │ ''${YELLOW}! ''${_Z_WARNS}''${OFF}"
        printf '%s┗━ ∑%s %s✔ %d%s%s %s│ Finished at %s after %ds%s\n' "$GRAY" "$OFF" "$GREEN" "$_Z_OKS" "$OFF" "$warn_str" "$GRAY" "$(date +%H:%M:%S)" "$elapsed" "$OFF"
      }
      trap '_z_footer' EXIT
      step() { _Z_STEPS=$((_Z_STEPS + 1)); printf '%s>%s %s%s%s\n' "$BLUE" "$OFF" "$BOLD" "$*" "$OFF"; }
      ok()   { _Z_OKS=$((_Z_OKS + 1)); printf '  %s┃%s %s✔%s %s\n' "$GRAY" "$OFF" "$GREEN" "$OFF" "$*"; }
      warn() { _Z_WARNS=$((_Z_WARNS + 1)); printf '  %s┃%s %s!%s %s\n' "$GRAY" "$OFF" "$YELLOW" "$OFF" "$*"; }
      die()  { _Z_FAILED=1; printf '  %s┗━%s %s✘ error:%s %s\n' "$GRAY" "$OFF" "$RED" "$OFF" "$*" >&2; exit 1; }

      find_config() {
        for d in "''${ZENITH_DIR:-}" "$HOME/zenith/zenith" "$HOME/zenith" \
                 "$HOME/zenith/zenith-nixos" "$HOME/zenith/nixos" \
                 "$HOME/.config/zenith" "$HOME/.config/zenith-nixos" /etc/nixos; do
          [ -n "$d" ] && [ -f "$d/flake.nix" ] && { printf '%s' "$d"; return 0; }
        done
        return 1
      }

      usage() {
        cat <<'USAGE'
      zenith - manage this NixOS system

        zenith update [--rebuild|--check]  pull config updates, keeping your machine files
        zenith rebuild [switch|boot|test]  rebuild this host (default: switch)
        zenith rollback                    boot the previous generation
        zenith gc [days]                   delete generations older than N days (default 7)
        zenith clean [days]                deep disk cleanup: gc, temp files, caches, and logs
        zenith size [--ncdu [path]]        inspect Nix closure, largest packages & disk usage
        zenith check [--no-clean]          full cleanup, store sizing, boot/logs & bloat audit
        zenith doctor [--fix]              check and auto-heal system components
        zenith shell [switch|list|restart] manage & switch desktop shell (zenith, caelestia, end-4)
        zenith where                       print the config directory

      Anything after -- is passed through to nixos-rebuild.
      USAGE
      }

      CONFIG="$(find_config)" || die "no flake.nix found. Set ZENITH_DIR to your config directory."
      HOST="$(hostname)"

      cmd="''${1:-}"; shift || true

      case "$cmd" in
        update)
          [ -x "$CONFIG/update.sh" ] || die "update.sh missing from $CONFIG"
          exec "$CONFIG/update.sh" "$@"
          ;;

        rebuild)
          action="''${1:-switch}"
          [ -d "$CONFIG/hosts/$HOST" ] || die "no hosts/$HOST in $CONFIG -- see 'zenith doctor'"
          # nh when it is available: it shows a readable diff of what changed
          # and handles the sudo elevation itself. nixos-rebuild otherwise, so
          # this still works on a machine that has not enabled nh.
          if command -v nh >/dev/null 2>&1; then
            step "rebuilding $HOST ($action) via nh"
            exec nh os "$action" "$CONFIG#$HOST"
          else
            step "rebuilding $HOST ($action)"
            exec sudo nixos-rebuild "$action" --flake "$CONFIG#$HOST"
          fi
          ;;

        rollback)
          step "rolling back to the previous generation"
          exec sudo nixos-rebuild switch --rollback
          ;;

        gc)
          days="''${1:-7}"
          if [ "$days" = "0" ] || [ "$days" = "0d" ]; then
            step "removing all old generations"
            sudo nix-collect-garbage -d
            nix-collect-garbage -d || true
          else
            step "removing generations older than ''${days}d"
            sudo nix-collect-garbage --delete-older-than "''${days}d"
            nix-collect-garbage --delete-older-than "''${days}d" || true
          fi
          ok "done"
          ;;

        clean)
          days="''${1:-7}"
          disk_target="/"
          [ -d /nix ] && disk_target="/nix"
          [ -d /home ] && disk_target="/home"
          get_avail() { df -B1 --output=avail "$disk_target" 2>/dev/null | tail -n1 | tr -d ' '; }
          fmt_bytes() {
            awk -v b="$1" 'BEGIN {
              if (b >= 1073741824) printf "%.2f GiB", b / 1073741824;
              else if (b >= 1048576) printf "%.1f MiB", b / 1048576;
              else if (b >= 1024) printf "%.0f KiB", b / 1024;
              else printf "0 B";
            }'
          }
          avail_start=$(get_avail)

          s=$(get_avail)
          if [ "$days" = "0" ] || [ "$days" = "0d" ]; then
            step "1/8: running Nix garbage collection (deleting all old generations)"
            sudo nix-collect-garbage -d 2>/dev/null || nix-collect-garbage -d || true
            nix-collect-garbage -d 2>/dev/null || true
          else
            step "1/8: running Nix garbage collection (deleting generations older than ''${days}d)"
            sudo nix-collect-garbage --delete-older-than "''${days}d" 2>/dev/null || nix-collect-garbage --delete-older-than "''${days}d" || true
            nix-collect-garbage --delete-older-than "''${days}d" || true
          fi
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "generations cleaned (freed $(fmt_bytes "$d"))"

          s=$(get_avail)
          step "2/8: removing build symlinks, /tmp nix-build dirs, and stale temp files"
          rm -rf "$CONFIG/result" "$CONFIG"/result-* "$HOME/result" "$HOME"/result-* 2>/dev/null || true
          sudo rm -rf /tmp/nix-* /tmp/nix-build-* /var/tmp/nix-* 2>/dev/null || rm -rf /tmp/nix-* /tmp/nix-build-* /var/tmp/nix-* 2>/dev/null || true
          find /tmp -maxdepth 1 -user "$(id -u)" -mtime +1 -exec rm -rf {} + 2>/dev/null || true
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "temp files purged (freed $(fmt_bytes "$d"))"

          s=$(get_avail)
          step "3/8: clearing browser, Electron, Steam & Gemini logs/caches (preserving logins & profiles)"
          for b in zen thorium BraveSoftware chromium chromium-headless mozilla floorp librewolf google-chrome vivaldi epiphany; do
            rm -rf "$HOME/.cache/$b" 2>/dev/null || true
          done
          for prof in "$HOME/.zen"/*/ "$HOME/.mozilla/firefox"/*/; do
            [ -d "$prof" ] || continue
            rm -rf "''${prof:?}/cache2" "''${prof:?}/startupCache" "''${prof:?}/shader-cache" "''${prof:?}/minidumps" "''${prof:?}/crashes" "''${prof:?}/saved-telemetry-pings" 2>/dev/null || true
          done
          for app in BraveSoftware/Brave-Browser thorium chromium chromium-headless google-chrome "YouTube Music" figma-linux Element Cursor antigravity obsidian Code zed; do
            base="$HOME/.config/$app"
            [ -d "$base" ] || continue
            for sub in Cache "Code Cache" GPUCache CachedData GrShaderCache ShaderCache DawnGraphiteCache DawnWebGPUCache GraphiteDawnCache "Crashpad/completed" logs; do
              rm -rf "''${base:?}/$sub" "''${base:?}/Default/$sub" 2>/dev/null || true
            done
            rm -rf "''${base:?}/Default/Service Worker/CacheStorage" "''${base:?}/Service Worker/CacheStorage" 2>/dev/null || true
          done
          rm -rf "$HOME/.config/vesktop/sessionData/Cache" "$HOME/.config/vesktop/sessionData/Code Cache" \
                 "$HOME/.config/vesktop/sessionData/GPUCache" "$HOME/.config/vesktop/sessionData/Service Worker/CacheStorage" \
                 "$HOME/.local/share/Steam/logs"/* "$HOME/.local/share/Steam/appcache/httpcache"/* \
                 "$HOME/.local/share/zed/logs"/* "$HOME/.gemini"/antigravity-*/log/* 2>/dev/null || true
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "browser and app caches cleared (freed $(fmt_bytes "$d"))"

          s=$(get_avail)
          step "4/8: clearing developer & package manager caches (npm, uv, pip, pnpm, cargo, nix)"
          rm -rf "$HOME/.npm/_cacache" "$HOME/.npm/_logs" "$HOME/.npm/_npx" 2>/dev/null || true
          rm -rf "$HOME/.cache/uv" "$HOME/.cache/pip" "$HOME/.cache/pnpm" "$HOME/.cache/yarn" \
                 "$HOME/.cache/prisma" "$HOME/.cache/node" "$HOME/.cache/typescript" \
                 "$HOME/.cache/go-build" "$HOME/.cache/ms-playwright" \
                 "$HOME/.cache/nix" "$HOME/.cache/nh" "$HOME/.cache/nixpkgs-review" 2>/dev/null || true
          rm -rf "$HOME/.local/share/pnpm/store" "$HOME/.cargo/registry/cache" "$HOME/.cargo/git/db" 2>/dev/null || true
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "developer caches cleared (freed $(fmt_bytes "$d"))"

          s=$(get_avail)
          step "5/8: clearing thumbnails, GPU shader caches, and trash"
          rm -rf "$HOME/.cache/thumbnails"/* "$HOME/.cache/fontconfig" \
                 "$HOME/.cache/mesa_shader_cache"* "$HOME/.cache/qtshadercache"* "$HOME/.cache/nvidia" 2>/dev/null || true
          rm -rf "$HOME/.local/share/Trash"/* "$HOME/.local/share/recently-used.xbel" 2>/dev/null || true
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "thumbnails, shaders, and trash emptied (freed $(fmt_bytes "$d"))"

          s=$(get_avail)
          step "6/8: vacuuming systemd journals (>2d / >50M) and clearing coredumps"
          if [ "$(id -u)" -eq 0 ]; then
            journalctl --vacuum-time=2d --vacuum-size=50M 2>/dev/null || true
            rm -rf /var/lib/systemd/coredump/* 2>/dev/null || true
          elif command -v sudo >/dev/null 2>&1; then
            sudo journalctl --vacuum-time=2d --vacuum-size=50M 2>/dev/null || true
            sudo rm -rf /var/lib/systemd/coredump/* 2>/dev/null || true
          fi
          journalctl --user --vacuum-time=2d --vacuum-size=50M 2>/dev/null || true
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "journals and coredumps cleared (freed $(fmt_bytes "$d"))"

          s=$(get_avail)
          step "7/8: pruning unused Docker images, containers, and build cache"
          if command -v docker >/dev/null 2>&1 && (docker info >/dev/null 2>&1 || sudo docker info >/dev/null 2>&1); then
            (docker system prune -af 2>/dev/null || sudo docker system prune -af 2>/dev/null || true) >/dev/null
            e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
            ok "docker pruned (freed $(fmt_bytes "$d"))"
          else
            ok "docker not running (skipped)"
          fi

          s=$(get_avail)
          step "8/8: optimizing nix store (hardlinking identical files)"
          if [ "$(id -u)" -eq 0 ]; then
            nix-store --optimise 2>/dev/null || true
          elif command -v sudo >/dev/null 2>&1; then
            sudo nix-store --optimise 2>/dev/null || nix-store --optimise 2>/dev/null || true
          else
            nix-store --optimise 2>/dev/null || true
          fi
          e=$(get_avail); d=$((e - s)); [ "$d" -lt 0 ] && d=0
          ok "nix store optimized (freed $(fmt_bytes "$d"))"

          step "disk space summary"
          avail_end=$(get_avail)
          total_freed=$((avail_end - avail_start))
          [ "$total_freed" -lt 0 ] && total_freed=0
          ok "total freed: $(fmt_bytes "$total_freed")"
          df -h "$disk_target" | awk 'NR==1 || NR==2 {print "     " $0}'
          ok "cleanup complete"
          ;;

        where)
          printf '%s\n' "$CONFIG"
          ;;

        size)
          if [ "''${1:-}" = "--ncdu" ] || [ "''${1:-}" = "ncdu" ]; then
            target="''${2:-/nix/store}"
            command -v ncdu >/dev/null 2>&1 || die "ncdu is not installed"
            exec ncdu "$target"
          fi

          step "Nix store & system closure summary"
          df -h /nix/store | awk 'NR==1 || NR==2 {print "     " $0}'

          all_info=$(nix path-info --all -s 2>/dev/null || true)
          cur_info=$(nix path-info -rs /run/current-system 2>/dev/null || true)

          all_count=$(printf '%s\n' "$all_info" | grep -c '^/nix/store/' || true)
          all_bytes=$(printf '%s\n' "$all_info" | awk '{s += $2} END {printf "%.0f", s+0}')
          cur_count=$(printf '%s\n' "$cur_info" | grep -c '^/nix/store/' || true)
          cur_bytes=$(printf '%s\n' "$cur_info" | awk '{s += $2} END {printf "%.0f", s+0}')
          extra_count=$((all_count - cur_count))
          [ "$extra_count" -lt 0 ] && extra_count=0
          extra_bytes=$((all_bytes - cur_bytes))
          [ "$extra_bytes" -lt 0 ] && extra_bytes=0

          fmt_sz() {
            awk -v sz="$1" 'BEGIN {
              if (sz >= 1073741824) printf "%.2f GiB", sz/1073741824;
              else if (sz >= 1048576) printf "%.1f MiB", sz/1048576;
              else printf "%.1f KiB", sz/1024;
            }'
          }

          ok "total /nix/store NAR size: $(fmt_sz "$all_bytes") ($all_count store paths)"
          ok "active system (/run/current-system): $(fmt_sz "$cur_bytes") ($cur_count store paths)"
          ok "non-active paths (old gens / other roots / uncollected): $(fmt_sz "$extra_bytes") ($extra_count store paths)"

          sys_gens=$(find /nix/var/nix/profiles -maxdepth 1 -name 'system-*-link' 2>/dev/null | wc -l || echo 0)
          hm_gens=$(find "$HOME/.local/state/nix/profiles" "$HOME/.local/state/home-manager/gcroots" -maxdepth 1 2>/dev/null | wc -l || echo 0)
          auto_roots=$(find /nix/var/nix/gcroots/auto -maxdepth 1 -type l 2>/dev/null | wc -l || echo 0)
          ok "GC roots keeping paths: $sys_gens system generations, $hm_gens user/HM links, $auto_roots auto roots (result/.direnv)"

          step "top 20 largest paths in /nix/store (and why they exist)"
          cur_paths_file=$(mktemp)
          trap 'rm -f "$cur_paths_file"' EXIT
          printf '%s\n' "$cur_info" | awk '{print $1}' > "$cur_paths_file"

          printf '%s\n' "$all_info" \
            | sort -k2 -rn \
            | awk 'NR <= 20' \
            | while IFS=$'\t ' read -r spath sbytes _; do
                [ -z "$spath" ] && continue
                sname=''${spath#/nix/store/*-}
                hsz=$(fmt_sz "$sbytes")
                if grep -qxF "$spath" "$cur_paths_file" 2>/dev/null; then
                  why=$(nix why-depends /run/current-system "$spath" 2>/dev/null \
                    | awk '
                        NR > 1 {
                          sub(/^[^\/]*\//, "/");
                          sub(/^\/nix\/store\/[^-]+-/, "");
                          if ($0 != "" && NR <= 6) out = (out ? out " -> " : "") $0;
                        }
                        END { print out }
                      ' || true)
                  if [ -n "$why" ]; then
                    printf "     %9s  [active]    %s\n" "$hsz" "$sname"
                    printf "                  └─ via: %s\n" "$why"
                  else
                    printf "     %9s  [active]    %s\n" "$hsz" "$sname"
                  fi
                else
                  printf "     %9s  [non-active] %s (old gen / other root / dead)\n" "$hsz" "$sname"
                fi
              done

          step "top directories in $HOME"
          du -sh "$HOME"/.cache "$HOME"/.local/share "$HOME"/.config "$HOME"/.npm "$HOME"/.cargo "$HOME"/.zen "$HOME"/.gemini 2>/dev/null \
            | sort -hr \
            | awk '{printf "     %8s  %s\n", $1, $2}'

          echo ""
          ok "tip: run 'zenith clean' to remove old generations & dead store paths, or 'zenith size --ncdu' to browse /nix/store"
          ;;

        check)
          skip_clean=0
          for arg in "$@"; do
            case "$arg" in
              --no-clean|--dry-run) skip_clean=1 ;;
            esac
          done
          if [ "$skip_clean" -eq 0 ]; then
            "$0" clean
          fi
          exec python3 "${checkScript}" "$@"
          ;;

        shell)
          sub="''${1:-}"
          reset_shell_themes() {
            # 1. Clean up stray GTK Thunar styles
            rm -f "$HOME/.config/gtk-3.0/thunar.css" "$HOME/.config/gtk-4.0/thunar.css" 2>/dev/null || true

            # 2. Reset duplicate fuzzel color blocks if any
            if [ -f "$HOME/.config/fuzzel/fuzzel.ini" ]; then
              sed -i '/^\[colors\]/{n;:a;/^\[/!{d;n;ba;}}' "$HOME/.config/fuzzel/fuzzel.ini" 2>/dev/null || true
            fi

            # 3. Reset Caelestia OSC terminal color overrides
            rm -f "$HOME/.local/state/caelestia/sequences.txt" 2>/dev/null || true
            for pts in /dev/pts/[0-9]*; do
              [ -w "$pts" ] && printf '\033]104\007\033]110\007\033]111\007\033]112\007' > "$pts" 2>/dev/null || true
            done

            # 4. Reload Thunar daemon cleanly so file manager drops stale styling
            if command -v thunar >/dev/null 2>&1; then
              thunar -q 2>/dev/null || true
            fi
          }

          case "$sub" in
            list|ls)
              step "available desktop shells"
              current="zenith"
              if [ -f "$HOME/.config/zenith/active-shell" ]; then
                current="$(cat "$HOME/.config/zenith/active-shell" 2>/dev/null || echo "zenith")"
              fi
              for s in zenith caelestia end-4; do
                if [ "$s" = "$current" ]; then
                  printf '  * %s%s%s (active)\n' "$GREEN" "$s" "$OFF"
                else
                  printf '    %s\n' "$s"
                fi
              done
              ;;

            switch|use)
              target="''${2:-}"
              [ -n "$target" ] || die "usage: zenith shell switch <zenith|caelestia|end-4>"
              case "$target" in
                zenith)
                  step "switching desktop shell to zenith..."
                  mkdir -p "$HOME/.config/zenith"
                  printf '%s' "zenith" > "$HOME/.config/zenith/active-shell"
                  if [ -x "$HOME/.config/quickshell/launch.sh" ]; then
                    "$HOME/.config/quickshell/launch.sh" stop 2>/dev/null || true
                  fi
                  pkill -f 'caelestia-shell' 2>/dev/null || true
                  pkill -f '^quickshell( |$)' 2>/dev/null || true
                  reset_shell_themes
                  if command -v dconf >/dev/null 2>&1; then
                    dconf write /org/gnome/desktop/interface/gtk-theme "'adw-gtk3-dark'" 2>/dev/null || true
                    dconf write /org/gnome/desktop/interface/icon-theme "'Reversal-dark'" 2>/dev/null || true
                    dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'" 2>/dev/null || true
                  fi
                  if command -v gsettings >/dev/null 2>&1; then
                    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null || true
                    gsettings set org.gnome.desktop.interface icon-theme 'Reversal-dark' 2>/dev/null || true
                    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
                  fi
                  sleep 0.5
                  if [ -x "$HOME/.config/quickshell/launch.sh" ]; then
                    "$HOME/.config/quickshell/launch.sh" start
                  else
                    (setsid quickshell -d >/dev/null 2>&1 &)
                  fi
                  if [ -x "$HOME/.config/quickshell/scripts/zenith-theme.sh" ]; then
                    (setsid "$HOME/.config/quickshell/scripts/zenith-theme.sh" --dynamic >/dev/null 2>&1 &)
                  fi
                  if command -v hyprctl >/dev/null 2>&1; then
                    hyprctl reload >/dev/null 2>&1 || true
                  fi
                  ok "switched to zenith shell"
                  ;;
                caelestia)
                  step "switching desktop shell to caelestia..."
                  mkdir -p "$HOME/.config/zenith"
                  printf '%s' "caelestia" > "$HOME/.config/zenith/active-shell"
                  if [ -x "$HOME/.config/quickshell/launch.sh" ]; then
                    "$HOME/.config/quickshell/launch.sh" stop 2>/dev/null || true
                  fi
                  pkill -f '^quickshell( |$)' 2>/dev/null || true
                  pkill -f 'caelestia-shell' 2>/dev/null || true
                  reset_shell_themes
                  if command -v dconf >/dev/null 2>&1; then
                    dconf write /org/gnome/desktop/interface/icon-theme "'Reversal-dark'" 2>/dev/null || true
                  fi
                  if command -v gsettings >/dev/null 2>&1; then
                    gsettings set org.gnome.desktop.interface icon-theme 'Reversal-dark' 2>/dev/null || true
                  fi
                  mkdir -p "$HOME/.config/caelestia"
                  if [ ! -f "$HOME/.config/caelestia/cli.json" ]; then
                    printf '{\n  "theme": {\n    "iconTheme": "Reversal-dark",\n    "iconThemeDark": "Reversal-dark",\n    "iconThemeLight": "Reversal"\n  }\n}\n' > "$HOME/.config/caelestia/cli.json"
                  fi
                  if command -v caelestia >/dev/null 2>&1; then
                    caelestia scheme set -n dynamic 2>/dev/null || true
                    curr_wall=""
                    if [ -f "$HOME/.local/state/caelestia/wallpaper/path.txt" ]; then
                      curr_wall="$(cat "$HOME/.local/state/caelestia/wallpaper/path.txt" 2>/dev/null || true)"
                    elif [ -f "$HOME/.current_wallpaper" ]; then
                      curr_wall="$(cat "$HOME/.current_wallpaper" 2>/dev/null || true)"
                    fi
                    if [ -n "$curr_wall" ] && [ -f "$curr_wall" ]; then
                      caelestia wallpaper -f "$curr_wall" >/dev/null 2>&1 || true
                    fi
                  fi
                  if command -v dconf >/dev/null 2>&1; then
                    dconf write /org/gnome/desktop/interface/icon-theme "'Reversal-dark'" 2>/dev/null || true
                  fi
                  if command -v gsettings >/dev/null 2>&1; then
                    gsettings set org.gnome.desktop.interface icon-theme 'Reversal-dark' 2>/dev/null || true
                  fi
                  sleep 1
                  if command -v caelestia-shell >/dev/null 2>&1; then
                    (setsid caelestia-shell -d >/dev/null 2>&1 &)
                  else
                    die "caelestia-shell is not installed or not in PATH"
                  fi
                  if command -v hyprctl >/dev/null 2>&1; then
                    hyprctl reload >/dev/null 2>&1 || true
                  fi
                  ok "switched to caelestia shell"
                  ;;
                end-4)
                  step "switching desktop shell to end-4..."
                  mkdir -p "$HOME/.config/zenith"
                  printf '%s' "end-4" > "$HOME/.config/zenith/active-shell"
                  if [ -x "$HOME/.config/quickshell/launch.sh" ]; then
                    "$HOME/.config/quickshell/launch.sh" stop 2>/dev/null || true
                  fi
                  pkill -f 'caelestia-shell' 2>/dev/null || true
                  pkill -f '^quickshell( |$)' 2>/dev/null || true
                  reset_shell_themes
                  if command -v dconf >/dev/null 2>&1; then
                    dconf write /org/gnome/desktop/interface/icon-theme "'Reversal-dark'" 2>/dev/null || true
                  fi
                  if command -v gsettings >/dev/null 2>&1; then
                    gsettings set org.gnome.desktop.interface icon-theme 'Reversal-dark' 2>/dev/null || true
                  fi
                  sleep 1
                  if command -v end4-shell >/dev/null 2>&1; then
                    (setsid end4-shell -d >/tmp/quickshell-end4.log 2>&1 &)
                  else
                    export QML_IMPORT_PATH="${end4QmlPath}:''${QML_IMPORT_PATH:-}"
                    (setsid quickshell -d -p "${inputs.end-4-dots}/dots/.config/quickshell/ii" >/tmp/quickshell-end4.log 2>&1 &)
                  fi
                  if command -v hyprctl >/dev/null 2>&1; then
                    hyprctl reload >/dev/null 2>&1 || true
                  fi
                  ok "switched to end-4 shell"
                  ;;
                *)
                  die "unknown shell: $target (available: zenith, caelestia, end-4)"
                  ;;
              esac
              ;;

            start)
              current="zenith"
              if [ -f "$HOME/.config/zenith/active-shell" ]; then
                current="$(cat "$HOME/.config/zenith/active-shell" 2>/dev/null || echo "zenith")"
              fi
              if [ "$current" = "caelestia" ] && command -v caelestia-shell >/dev/null 2>&1; then
                (setsid caelestia-shell -d >/dev/null 2>&1 &)
              elif [ "$current" = "end-4" ]; then
                if command -v end4-shell >/dev/null 2>&1; then
                  (setsid end4-shell -d >/tmp/quickshell-end4.log 2>&1 &)
                else
                  export QML_IMPORT_PATH="${end4QmlPath}:''${QML_IMPORT_PATH:-}"
                  (setsid quickshell -d -p "${inputs.end-4-dots}/dots/.config/quickshell/ii" >/tmp/quickshell-end4.log 2>&1 &)
                fi
              else
                if [ -x "$HOME/.config/quickshell/launch.sh" ]; then
                  "$HOME/.config/quickshell/launch.sh" start
                else
                  (setsid quickshell -d >/dev/null 2>&1 &)
                fi
              fi
              ;;

            restart|"")
              step "restarting the active desktop shell"
              current="zenith"
              if [ -f "$HOME/.config/zenith/active-shell" ]; then
                current="$(cat "$HOME/.config/zenith/active-shell" 2>/dev/null || echo "zenith")"
              fi
              if [ "$current" = "caelestia" ]; then
                pkill -f 'caelestia-shell' 2>/dev/null || true
                sleep 1
                (setsid caelestia-shell -d >/dev/null 2>&1 &)
                ok "caelestia shell restarted"
              elif [ "$current" = "end-4" ]; then
                pkill -f '^quickshell( |$)' 2>/dev/null || true
                sleep 1
                if command -v end4-shell >/dev/null 2>&1; then
                  (setsid end4-shell -d >/tmp/quickshell-end4.log 2>&1 &)
                else
                  export QML_IMPORT_PATH="${end4QmlPath}:''${QML_IMPORT_PATH:-}"
                  (setsid quickshell -d -p "${inputs.end-4-dots}/dots/.config/quickshell/ii" >/tmp/quickshell-end4.log 2>&1 &)
                fi
                ok "end-4 shell restarted"
              else
                if [ -x "$HOME/.config/quickshell/launch.sh" ]; then
                  "$HOME/.config/quickshell/launch.sh" restart
                else
                  pkill -f '^quickshell( |$)' 2>/dev/null || true
                  sleep 1
                  (setsid quickshell -d >/dev/null 2>&1 &)
                fi
                ok "zenith shell restarted"
              fi
              ;;

            *)
              die "unknown shell subcommand: $sub (try 'zenith shell switch <name>' or 'zenith shell list')"
              ;;
          esac
          ;;

        doctor)
          step "config"
          printf '     directory: %s\n' "$CONFIG"
          printf '     hostname:  %s\n' "$HOST"
          if [ -d "$CONFIG/hosts/$HOST" ]; then
            ok "hosts/$HOST exists"
          else
            warn "no hosts/$HOST -- this host cannot be built"
            printf '       mkdir -p %s/hosts/%s\n' "$CONFIG" "$HOST"
            printf '       sudo nixos-generate-config --show-hardware-config > %s/hosts/%s/hardware-configuration.nix\n' "$CONFIG" "$HOST"
          fi

          step "identity"
          # Compared against whoever is running this, not against a hardcoded
          # name -- otherwise the author of the config gets warned about their
          # own perfectly correct configuration.
          configured="$(sed -n 's/.*user[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$CONFIG/vars.nix" 2>/dev/null | head -1)"
          if [ -z "$configured" ]; then
            warn "could not read user from vars.nix"
          elif [ "$configured" = "$(id -un)" ]; then
            ok "vars.nix user is $configured"
          else
            warn "vars.nix says user = \"$configured\" but you are $(id -un)"
            printf '       edit %s/vars.nix before rebuilding\n' "$CONFIG"
          fi

          step "desktop session"
          if pgrep -f 'polkitagent|polkit-gnome|polkit-kde' >/dev/null 2>&1; then
            ok "a polkit agent is running"
          else
            warn "no polkit agent -- privileged actions will fail silently"
          fi

          step "virtualisation"
          if command -v virsh >/dev/null 2>&1; then
            state="$(virsh -c qemu:///system net-info default 2>/dev/null | grep -i '^Active' | awk '{print $2}')"
            case "$state" in
              yes) ok "libvirt default network is active" ;;
              no)  warn "libvirt default network is inactive -- VMs will refuse to start"
                   printf '       sudo virsh net-start default && sudo virsh net-autostart default\n' ;;
              *)   printf '     libvirt not reporting a default network\n' ;;
            esac
          fi

          step "battery care"
          node=""
          for candidate in /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode \
                           /sys/class/power_supply/*/charge_control_end_threshold; do
            [ -e "$candidate" ] && { node="$candidate"; break; }
          done
          if [ -n "$node" ]; then
            if [ -w "$node" ]; then
              ok "charge limit is writable without a password"
            else
              warn "charge limit is read-only -- the desktop toggle needs a password prompt"
              printf '       a udev rule in modules/core/battery-care.nix fixes this; rebuild and reboot\n'
            fi
          fi

          step "audio subsystem"
          if pgrep -f 'pipewire' >/dev/null 2>&1 && pgrep -f 'wireplumber' >/dev/null 2>&1; then
            ok "pipewire and wireplumber are active"
          else
            warn "audio subsystem incomplete -- run 'systemctl --user restart pipewire wireplumber'"
          fi

          step "graphics & display"
          if [ -d "/dev/dri" ]; then
            ok "hardware rendering device nodes present (/dev/dri)"
          else
            warn "no /dev/dri render devices detected"
          fi

          step "desktop shell & daemons"
          if pgrep -f 'quickshell' >/dev/null 2>&1; then
            ok "zenith-shell (quickshell) is running"
          else
            warn "zenith-shell is not currently running"
          fi
          if command -v awww >/dev/null 2>&1; then
            if awww query >/dev/null 2>&1; then
              ok "awww wallpaper daemon is active"
            else
              warn "awww-daemon is not running"
            fi
          fi

          step "store"
          printf '     %s\n' "$(du -sh /nix/store 2>/dev/null | cut -f1) in /nix/store"
          printf '     %s system generations\n' "$(sudo nix-env --list-generations -p /nix/var/nix/profiles/system 2>/dev/null | wc -l)"
          ;;

        ""|-h|--help|help) usage ;;
        *) die "unknown command: $cmd (try 'zenith help')" ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [ zenith ];
}
