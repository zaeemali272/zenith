#!/usr/bin/env bash
export PATH="/etc/profiles/per-user/${USER:-$(id -un)}/bin:/run/current-system/sw/bin:$HOME/.nix-profile/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"

ACTION="${1:-}"
DIR="${2:-}"

shell_running() {
    pgrep -f '(^|/)(\.?quickshell|caelestia-shell)(-wrap|-wrapped)?( |$)' >/dev/null 2>&1
}

send_notify() {
    local val="$1" tag="$2" msg="$3"
    # Quickshell / Caelestia render native PipeWire & backlight OSDs directly;
    # sending notify-send there spams duplicate regular notifications.
    if shell_running; then
        return 0
    fi
    if command -v notify-send >/dev/null 2>&1; then
        local id_file="/tmp/zenith-osd-${tag}.id"
        local rep_args=()
        if [ -r "$id_file" ]; then
            local prev_id
            prev_id="$(cat "$id_file" 2>/dev/null || true)"
            if [[ "$prev_id" =~ ^[0-9]+$ ]]; then
                rep_args=(-r "$prev_id")
            fi
        fi
        local new_id
        new_id=$(notify-send \
            -p "${rep_args[@]}" \
            -t 1000 \
            -h "int:value:$val" \
            -h "string:x-canonical-private-synchronous:$tag" \
            -h "string:category:$tag" \
            "$msg" 2>/dev/null || true)
        if [[ "$new_id" =~ ^[0-9]+$ ]]; then
            printf '%s' "$new_id" > "$id_file"
        fi
    fi
}

case "$ACTION" in
brightness)
    STEP=3
    # Find sysfs backlight path if available
    SYSFS_BACKLIGHT=""
    for b in /sys/class/backlight/*; do
        if [ -d "$b" ]; then
            SYSFS_BACKLIGHT="$b"
            break
        fi
    done

    # Target display backlight class explicitly; bail cleanly on desktops with no backlight
    DEV_FLAG=""
    if brightnessctl -c backlight info >/dev/null 2>&1; then
        DEV_FLAG="-c backlight"
    elif [ -z "$SYSFS_BACKLIGHT" ]; then
        exit 0
    fi

    CUR_RAW=$(brightnessctl $DEV_FLAG get 2>/dev/null || echo 0)
    MAX=$(brightnessctl $DEV_FLAG max 2>/dev/null || echo 100)
    if (( MAX <= 0 )); then
        if [ -n "$SYSFS_BACKLIGHT" ] && [ -r "$SYSFS_BACKLIGHT/max_brightness" ]; then
            MAX=$(cat "$SYSFS_BACKLIGHT/max_brightness")
        else
            MAX=100
        fi
    fi

    CUR=$(( (CUR_RAW * 100 + MAX / 2) / MAX ))

    set_backlight_perc() {
        local target_perc="$1"
        (( target_perc < 1 )) && target_perc=1
        (( target_perc > 100 )) && target_perc=100
        if [ -n "$SYSFS_BACKLIGHT" ]; then
            local dev_name raw sid spath
            dev_name="$(basename "$SYSFS_BACKLIGHT")"
            raw=$(( (target_perc * MAX + 50) / 100 ))
            (( raw < 1 )) && raw=1
            if [ -w "$SYSFS_BACKLIGHT/brightness" ] && echo "$raw" > "$SYSFS_BACKLIGHT/brightness" 2>/dev/null; then
                return 0
            fi
            sid="$(loginctl list-sessions --no-legend 2>/dev/null | awk '$4 != "-" && $4 != "" {print $1; exit}')"
            [ -n "$sid" ] || sid="$(loginctl list-sessions --no-legend 2>/dev/null | awk '{print $1; exit}')"
            if [ -n "$sid" ]; then
                spath="$(busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager GetSession s "$sid" 2>/dev/null | awk '{print $2}' | tr -d '"')"
                if [ -n "$spath" ]; then
                    busctl call org.freedesktop.login1 "$spath" org.freedesktop.login1.Session SetBrightness ssu backlight "$dev_name" "$raw" >/dev/null 2>&1 && return 0
                fi
            fi
        fi
        return 1
    }

    set_backlight_raw() {
        local raw="$1"
        (( raw < 1 )) && raw=1
        (( raw > MAX )) && raw=$MAX
        if [ -n "$SYSFS_BACKLIGHT" ] && [ -w "$SYSFS_BACKLIGHT/brightness" ]; then
            echo "$raw" > "$SYSFS_BACKLIGHT/brightness" 2>/dev/null && return 0
        fi
        brightnessctl $DEV_FLAG -q set "$raw" >/dev/null 2>&1 && return 0
        return 1
    }

    smooth_backlight_to() {
        local target_raw="$1"
        (( target_raw < 1 )) && target_raw=1
        (( target_raw > MAX )) && target_raw=$MAX
        local steps=4
        local diff=$(( target_raw - CUR_RAW ))
        local i intermediate
        for (( i = 1; i < steps; i++ )); do
            intermediate=$(( CUR_RAW + (diff * i) / steps ))
            set_backlight_raw "$intermediate" || true
            sleep 0.012
        done
        set_backlight_raw "$target_raw" || set_backlight_perc "$NEW_PERC" || true
    }

    case "$DIR" in
        up)
            NEW_PERC=$(( CUR + STEP ))
            if (( NEW_PERC > 100 )); then NEW_PERC=100; fi
            TARGET_RAW=$(( (NEW_PERC * MAX + 50) / 100 ))
            smooth_backlight_to "$TARGET_RAW"
            ;;
        down)
            NEW_PERC=$(( CUR - STEP ))
            if (( NEW_PERC < 1 )); then NEW_PERC=1; fi
            TARGET_RAW=$(( (NEW_PERC * MAX + 50) / 100 ))
            smooth_backlight_to "$TARGET_RAW"
            ;;
    esac

    CUR_RAW=$(brightnessctl $DEV_FLAG get 2>/dev/null || echo 0)
    if [ -n "$SYSFS_BACKLIGHT" ] && [ -r "$SYSFS_BACKLIGHT/actual_brightness" ]; then
        CUR_RAW=$(cat "$SYSFS_BACKLIGHT/actual_brightness" 2>/dev/null || echo "$CUR_RAW")
    fi
    CUR=$(( (CUR_RAW * 100 + MAX / 2) / MAX ))

    if (( CUR <= 33 )); then
        icon="🔅"
    elif (( CUR <= 66 )); then
        icon="☀️"
    else
        icon="🔆"
    fi

    if shell_running; then
        quickshell ipc --any-display call zenith:brightness sync "$CUR" >/dev/null 2>&1 &
    else
        send_notify "$CUR" brightness "$icon  Brightness ${CUR}%"
    fi
    ;;

volume)
    STEP=3
    # Under Quickshell/Caelestia, VolumeService tracks PipeWire live and renders the OSD.
    # Avoid double wpctl/awk/grep calls on every key-repeat so holding the key stays crisp.
    if shell_running; then
        case "$DIR" in
            up)
                wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 2>/dev/null || true
                wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ "${STEP}%+" 2>/dev/null || true
                ;;
            down)
                wpctl set-volume @DEFAULT_AUDIO_SINK@ "${STEP}%-" 2>/dev/null || true
                ;;
            mute)
                wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle 2>/dev/null || true
                ;;
        esac
        STATUS=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo "Volume: 0.00")
        VOL=$(awk '{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\.[0-9]+$/) {print int($i*100+0.5); exit}}' <<<"$STATUS")
        IS_MUTED=$(grep -q MUTED <<<"$STATUS" && echo true || echo false)
        quickshell ipc --any-display call zenith:volume sync "${VOL:-0}" "$IS_MUTED" >/dev/null 2>&1 &
        exit 0
    fi

    STATUS=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo "Volume: 0.00")
    VOL=$(awk '{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\.[0-9]+$/) {print int($i*100+0.5); exit}}' <<<"$STATUS")
    VOL="${VOL:-0}"
    MUTED=$(grep -q MUTED <<<"$STATUS" && echo 1 || echo 0)

    case "$DIR" in
        up)
            if (( MUTED )); then
                wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 2>/dev/null || true
            fi
            wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ "${STEP}%+" 2>/dev/null || true
            ;;
        down)
            wpctl set-volume @DEFAULT_AUDIO_SINK@ "${STEP}%-" 2>/dev/null || true
            ;;
        mute)
            wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle 2>/dev/null || true
            ;;
    esac

    STATUS=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo "Volume: 0.00")
    VOL=$(awk '{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\.[0-9]+$/) {print int($i*100+0.5); exit}}' <<<"$STATUS")
    VOL="${VOL:-0}"

    if grep -q MUTED <<<"$STATUS"; then
        send_notify 0 volume "  Muted"
    else
        if (( VOL == 0 )); then
            icon=""
        elif (( VOL <= 30 )); then
            icon=""
        else
            icon=""
        fi
        send_notify "$VOL" volume "$icon  Volume ${VOL}%"
    fi
    ;;
esac