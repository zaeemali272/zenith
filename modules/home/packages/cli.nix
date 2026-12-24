{ pkgs, inputs, ... }: {
  home.packages = with pkgs; [
    inputs.catfetch.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.nectarlink.packages.${pkgs.stdenv.hostPlatform.system}.default
    ripgrep
    fd
    jq
    dua
    eza
    fzf
    ncdu
    zoxide
    fastfetch
    krabby
    github-cli
    claude-code
    yt-dlp
    proton-vpn-cli
    wireguard-tools
  ];
}
