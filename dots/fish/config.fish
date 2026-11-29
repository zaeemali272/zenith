if status is-interactive
    set fish_greeting
    if test -f ~/.cache/zenith/zenith-fzf.fish
        source ~/.cache/zenith/zenith-fzf.fish
    end
end

# Enable Starship prompt
if type -q starship
    starship init fish | source
end

if test -z "$DISPLAY" -a -z "$WAYLAND_DISPLAY" -a (tty) = "/dev/tty1"
    if type -q systemd-detect-virt; and systemd-detect-virt -q
        set -gx LIBGL_ALWAYS_SOFTWARE 1
        set -gx AQ_NO_MODIFIERS 1
        set -gx WLR_RENDERER_ALLOW_SOFTWARE 1
        set -gx WLR_NO_HARDWARE_CURSORS 1
    end
    if type -q start-hyprland
        start-hyprland >/tmp/hyprland-tty1.log 2>&1
        echo "start-hyprland exited ($status). Check /tmp/hyprland-tty1.log"
    end
end

set -Ux GTK_THEME dynamic-materia-dark
set -Ux QT_QPA_PLATFORMTHEME qt5ct
set -Ux QT_STYLE_OVERRIDE kvantum-dark
set -Ux GTK_ICON_THEME OneUI-dark

set -U fish_user_paths $HOME/.local/bin $fish_user_paths
