{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.default.boot-splash;
  themeName = "boot-splash";

  # Sprites are drawn for a 1080p screen; theme.script scales them on others.
  svg = width: height: body: ''
    <svg xmlns="http://www.w3.org/2000/svg" width="${toString width}" height="${toString height}">${body}</svg>
  '';
  sprites = {
    check = svg 24 24 ''<path d="M4 13l5 6L20 5" fill="none" stroke="#6fdc2b" stroke-width="2.6"/>'';
    current = svg 24 24 ''<path d="M8 4l8 8-8 8" fill="none" stroke="#2f8fff" stroke-width="2.6"/>'';
    box = svg 480 56 ''<rect x="1" y="1" width="478" height="54" rx="14" fill="#06122a" fill-opacity="0.82" stroke="#2f8fff" stroke-opacity="0.7" stroke-width="1.5"/>'';
    lock = svg 24 24 ''
      <path d="M7 11V8a5 5 0 0 1 10 0v3" fill="none" stroke="#5fb8ff" stroke-width="2.2"/>
      <rect x="4" y="11" width="16" height="11" rx="2.5" fill="#5fb8ff"/>'';
    bullet = svg 10 10 ''<circle cx="5" cy="5" r="4.5" fill="#e8eef7"/>'';
    track = svg 1326 14 ''<rect width="1326" height="14" rx="7" fill="#ffffff" fill-opacity="0.13"/>'';
    # The filled part is a stretched middle between two round caps.
    fill-left = svg 7 14 ''<circle cx="7" cy="7" r="7" fill="#2f6bff"/>'';
    fill-right = svg 7 14 ''<circle cx="0" cy="7" r="7" fill="#1fa5ff"/>'';
    fill = svg 256 14 ''
      <defs><linearGradient id="g"><stop stop-color="#2f6bff"/><stop offset="1" stop-color="#1fa5ff"/></linearGradient></defs>
      <rect width="256" height="14" fill="url(#g)"/>'';
  };

  theme =
    pkgs.runCommandLocal "plymouth-theme-${themeName}"
      {
        nativeBuildInputs = [
          pkgs.imagemagick
          pkgs.librsvg
        ];
      }
      ''
        dir=$out/share/plymouth/themes/${themeName}
        mkdir -p $dir
        magick ${cfg.background} -filter Lanczos -resize 1920x1080^ \
          -gravity center -extent 1920x1080 -strip PNG24:$dir/background.png
        ${concatStrings (
          mapAttrsToList (name: text: ''
            rsvg-convert ${pkgs.writeText "${name}.svg" text} -o $dir/${name}.png
          '') sprites
        )}
        cp ${./theme.script} $dir/${themeName}.script
        cat > $dir/${themeName}.plymouth <<EOF
        [Plymouth Theme]
        Name=${themeName}
        Description=Full-screen image with boot status, progress and passphrase entry
        ModuleName=script

        [script]
        ImageDir=$dir
        ScriptFile=$dir/${themeName}.script
        EOF
      '';
in
{
  options.default.boot-splash = with types; {
    enable = mkEnableOption "graphical boot splash with a LUKS passphrase prompt";

    background = mkOption {
      type = path;
      default = ./background.png;
      description = ''
        Boot image, in any format ImageMagick reads.  It is cropped to 16:9.
        Keep the area under the middle calm: the passphrase box, the status
        lines (bottom left) and the progress bar are drawn over it.
      '';
    };
  };

  config = mkIf cfg.enable {
    boot.plymouth = {
      enable = true;
      theme = themeName;
      themePackages = [ theme ];
      font = "${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMonoNL-Regular.ttf";
      # Draw on the firmware framebuffer.  Otherwise the prompt waits for a GPU
      # driver, which would have to go into the initrd (and so onto /boot).
      extraConfig = "UseSimpledrm=1";
    };
    # Plymouth starts again from the real root at shutdown and needs the font.
    fonts.packages = [ pkgs.jetbrains-mono ];

    # Keep kernel and systemd messages off the screen before the splash; errors
    # still show, and Esc switches to the full log.
    boot.kernelParams = [ "quiet" ];
    boot.consoleLogLevel = mkDefault 3;
  };
}
