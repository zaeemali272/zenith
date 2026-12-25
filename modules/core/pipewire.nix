{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.libcamera ];

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber = {
      enable = true;
      extraConfig.wireplumber = {
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };

    extraConfig.pipewire."92-quantum" = {
      "context.properties" = {
        "default.clock.quantum" = 1024;
        "default.clock.min-quantum" = 512;
      };
    };

    extraConfig.pipewire."91-null-sinks" = {
      "context.objects" = [
        {
          factory = "adapter";
          args = {
            "factory.name" = "support.null-audio-sink";
            "node.name" = "stream-sink";
            "node.description" = "Stream Sink";
            "media.class" = "Audio/Sink";
            "object.linger" = true;
            "audio.position" = "[ FL FR ]";
          };
        }
      ];
    };
  };
}