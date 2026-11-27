{
  user = "zain";
  fullName = "zain";
  email = "zainsherjil@gmail.com";
  hostname = "nixos";

  # Where this repository lives. nh and the zenith command both read it, so a
  # clone in a different directory does not silently point them at nothing.
  configDir = "/home/zain/zenith/zenith";
  
  timeZone = "Asia/Karachi";
  locale = "en_US.UTF-8";
  keyboardLayout = "us";

  gpu = "amd"; # Options: "intel", "amd", "nvidia"
  hasBluetooth = true;

  monitors = [
    ", preferred, auto, 1"
  ];
}
