{
  lib,
  writeShellApplication,
  runCommandLocal,
  writeText,
  quickshell,
  vazir-fonts,
  coreutils,
  cornerRadius ? 10,
  themeColors ? {
    bg = "1e1e2e";
    bgAlt = "181825";
    surface = "313244";
    surfaceAlt = "45475a";
    fg = "cdd6f4";
    fgMuted = "a6adc8";
    accent = "F48FB1";
    accent2 = "78A8FF";
    urgent = "f38ba8";
    ok = "a6e3a1";
  },
}:

# "Today" overlay: clock, Jalali calendar, media controls and a quick note that
# is appended to $JOURNALS/YYYY-MM-DD.md. Works on niri and Hyprland.
#
#   emrooz          open it, or close it if it is already open
#
# Esc or a click outside closes it; PageUp/PageDown change the month. To follow
# the desktop theme, override themeColors and cornerRadius from default.theme.
let
  theme = writeText "theme.js" ''
    .pragma library
    const rounding = ${toString cornerRadius};
    const palette = ${builtins.toJSON (lib.mapAttrs (_: hex: "#${hex}") themeColors)};
  '';

  config = runCommandLocal "emrooz-config" { } ''
    mkdir -p $out/fonts
    cp ${./shell.qml} $out/shell.qml
    cp ${./Today.qml} $out/Today.qml
    cp ${./jalali.js} $out/jalali.js
    cp ${theme} $out/theme.js
    for weight in Light Regular Bold; do
      cp ${vazir-fonts}/share/fonts/truetype/Vazirmatn-$weight.ttf $out/fonts/
    done
  '';
in
writeShellApplication {
  passthru.qml = config;
  name = "emrooz";
  runtimeInputs = [
    quickshell
    coreutils
  ];
  text = ''
    if quickshell kill --path ${config} >/dev/null 2>&1; then
      exit 0
    fi
    exec quickshell --path ${config} "$@"
  '';
}
