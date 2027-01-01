{ lib, pkgs, vars, ... }:

{
  home.packages = [ pkgs.babelfish ];

  programs.fish = {
    enable = true;
    shellAliases = {
      neofetch = "catfetch";
      ls = "eza --icons";
      ll = "eza -la --icons --git";
      tree = "eza --tree --icons";
    };

    plugins = with pkgs.fishPlugins; [
      { name = "fzf-fish"; src = fzf-fish.src; }
      { name = "done"; src = done.src; }
      { name = "bass"; src = bass.src; }
      { name = "autopair"; src = autopair.src; }
      { name = "puffer"; src = puffer.src; }
      { name = "sponge"; src = sponge.src; }
    ];

    interactiveShellInit = ''
      set -g fish_greeting

      # Dynamic Zenith theme (FZF & syntax colors)
      if test -f ~/.cache/zenith/zenith-fzf.fish
        source ~/.cache/zenith/zenith-fzf.fish
      end

      # Modern tool hooks
      if type -q zoxide
        zoxide init fish | source
      end

      if type -q direnv
        direnv hook fish | source
      end

      # Run Catfetch on initial interactive launch
      if status is-interactive
        function __zenith_smart_enter
          set -l cmd (commandline)
          if test -n "$cmd"
            commandline --is-valid >/dev/null 2>&1
            set -l valid_rc $status
            # 1 = syntax error (0 = valid, 2 = incomplete multiline)
            if test $valid_rc -eq 1; or string match -rq '^\s*export\s+[A-Za-z_][A-Za-z0-9_]*=~/' -- "$cmd"
              if type -q babelfish
                set -l translated (printf '%s\n' "$cmd" | babelfish 2>/dev/null | string collect)
                if test $status -eq 0 -a -n "$translated"
                  if printf '%s\n' "$translated" | fish -n >/dev/null 2>&1
                    commandline -r -- "$translated"
                  end
                end
              end
            end
          end
          commandline -f execute
        end
        bind \r __zenith_smart_enter
        bind \n __zenith_smart_enter

        if test -z "$NVIM" -a -z "$YAZI_LEVEL" -a -z "$RANGER_LEVEL" -a "$TERM" != "dumb"
          set -l current_tty (tty 2>/dev/null)
          if test -n "$current_tty" -a "$current_tty" != "not a tty"
            if test "$CATFETCH_TTY" != "$current_tty"
              set -gx CATFETCH_TTY "$current_tty"
              set -g CATFETCH_SHOWN 1
              if type -q catfetch
                catfetch
              else if test -x ~/.local/bin/catfetch
                ~/.local/bin/catfetch
              end
            end
          else if not set -q CATFETCH_SHOWN
            set -g CATFETCH_SHOWN 1
            if type -q catfetch
              catfetch
            else if test -x ~/.local/bin/catfetch
              ~/.local/bin/catfetch
            end
          end
        end
      end
    '';

    functions = (lib.optionalAttrs (vars.user == "zaeem") {
      # gituser <account>  - switch which GitHub account git uses from now on.
      #   gituser zaeem     -> zaeemali272 (personal)
      #   gituser zenova    -> ZENOVA-WEB
      # Sets the commit identity in the current repo (if in one) and makes
      # gh hand git that account's token for pushes and pulls.
      gituser = ''
        set -l login; set -l name; set -l email
        switch "$argv[1]"
          case zaeem zaeemali272
            set login zaeemali272; set name zaeem; set email zaeemali272@gmail.com
          case zenova zenovadevs ZENOVA-WEB
            set login ZENOVA-WEB; set name zenovadevs; set email zenovadevs@gmail.com
          case ayahlink ayahlinkacademy
            set login ayahlink; set name ayahlink; set email ayahlinkacademy@gmail.com
          case '*'
            echo "usage: gituser zaeem | zenova | ayahlink"; return 1
        end
        gh auth switch -h github.com -u $login; or return 1
        if git rev-parse --is-inside-work-tree >/dev/null 2>&1
          git config user.name $name
          git config user.email $email
          echo "this repo now commits as $name <$email>"
        end
        echo "git now pushes/pulls as $login"
      '';
    }) // {
    };
  };
}
