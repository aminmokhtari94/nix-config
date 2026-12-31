{ pkgs, ... }:
{
  home = {
    enableNixpkgsReleaseCheck = false;
    username = "amin";
    homeDirectory = "/home/amin";
    # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
    stateVersion = "24.11";
  };
  # Nicely reload system units when changing configs
  #systemd.user.startServices = "sd-switch";

  default = {
    theme.name = "embark";
    gpg.enable = false;
    kube.enable = true;
    vpn.enable = true;
    lang = {
      go.enable = true;
      nodejs.enable = true;
      python.enable = true;
      cpp.enable = true;
      esp-idf.enable = true;
    };
    desktop = {
      enable = true;
      apps = with pkgs; [
        mongodb-compass
        postman
        # default.mqtt-explorer
        # redisinsight
      ];
      wayland = {
        hyprland = {
          enable = true;
          autostart = [ "Throne" ];
          lockOnStart = true; # system auto-logs in after power loss
          screensaver.enable = true; # after 5 min
          lockAfter = 15 * 60;
        };
        niri = {
          enable = false;
          autostart = [ "Throne" ];
          lockOnStart = true;
        };
      };
      browser.enable = true;
      kitty.enable = true;
      gtk.enable = true;
      wayland.waybar.enable = true;
      wayland.ironbar = {
        enable = false;
        desktop = true; # drop battery/network modules
      };
      wayland.launcher = {
        enable = true;
        backend = "fuzzel";
      };
      wayland.shaders = {
        enable = true;
        style = "warm"; # try "crt" or "vignette"
      };
      swaync.enable = true;
      nm-applet.enable = true;
      editor = {
        vscode.enable = false;
        cursor.enable = false;
      };
      wine.enable = false;
    };
    agent = {
      claude.enable = true;
      codex.enable = true;
    };
  };

  keyboard = {
    options = "grp:alt_shift_toggle";
  };

  monitors = [
    {
      name = "DP-3";
      width = 1920;
      height = 1080;
      scale = "1";
      transform = "1";
      refreshRate = 60;
      workspaces = [
        "7"
        "8"
        "9"
      ];
      wallpaper = "~/Pictures/wallpaper-DP-3.jpg";
    }
    {
      name = "DP-1";
      width = 1920;
      height = 1080;
      x = 1080;
      scale = "1";
      refreshRate = 60;
      workspaces = [
        "1"
        "2"
        "3"
      ];
      wallpaper = "~/Pictures/wallpaper-DP-1.jpg";
    }
    {
      name = "DP-2";
      width = 1920;
      height = 1080;
      x = 3000;
      scale = "1";
      refreshRate = 60;
      workspaces = [
        "4"
        "5"
        "6"
      ];
      scrollLayout = true;
      wallpaper = "~/Pictures/wallpaper-DP-2.jpg";
    }
  ];

}
