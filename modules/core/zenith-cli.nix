{ pkgs, inputs, ... }:

{
  environment.systemPackages = [
    inputs.zenith-cli.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
