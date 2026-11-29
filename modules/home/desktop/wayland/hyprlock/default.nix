{
  lib,
  config,
  ...
}:
with lib; let
  wl = config.default.desktop.wayland;
in {
  # Styled hyprlock, shared by the Hyprland and niri sessions.
  config = mkIf (wl.hyprland.enable || wl.niri.enable) {
    programs.hyprlock = {
      enable = true;
      settings = {
        general = {
          disable_loading_bar = true;
          hide_cursor = true;
          no_fade_in = false;
          ignore_empty_input = true;
        };

        background = [
          {
            path = "screenshot";
            blur_passes = 3;
            blur_size = 8;
          }
        ];

        label = {
          text = "$LAYOUT";
          color = "rgba(200, 200, 200, 1.0)";
          font_size = 14;
          font_family = "Noto Sans";
          position = "0, 10";
          halign = "center";
          valign = "bottom";
        };

        input-field = [
          {
            size = "200, 50";
            position = "0, -80";
            monitor = "";
            dots_center = true;
            fade_on_empty = false;
            font_color = "rgb(202, 211, 245)";
            inner_color = "rgb(91, 96, 120)";
            outer_color = "rgb(24, 25, 38)";
            outline_thickness = 5;
            placeholder_text = "Password...";
            shadow_passes = 2;
          }
        ];
      };
    };
  };
}
