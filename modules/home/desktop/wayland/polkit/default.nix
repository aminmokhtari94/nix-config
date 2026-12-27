{
  lib,
  config,
  pkgs,
  ...
}:
with lib; let
  wl = config.default.desktop.wayland;
in {
  # Password prompts for apps that need admin rights, shared by the Hyprland
  # and niri sessions.
  config = mkIf (wl.hyprland.enable || wl.niri.enable) {
    systemd.user.services.polkit-agent = {
      Unit = {
        Description = "polkit authentication agent";
        PartOf = ["graphical-session.target"];
        After = ["graphical-session.target"];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };
      Service = {
        ExecStart = "${pkgs.mate-polkit}/libexec/polkit-mate-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
