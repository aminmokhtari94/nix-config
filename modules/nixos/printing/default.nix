{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.default.printing;

  epsonscanConf = pkgs.writeText "epsonscan2.conf" ''
    [Network]

    IP=${cfg.address}
  '';
in
{
  options.default.printing = with types; {
    enable = mkEnableOption "Epson L3250 network printer and scanner";

    address = mkOption {
      type = str;
      default = "192.168.111.42";
      description = ''
        Printer IP.  It sits on another subnet (192.168.111.0/24, routed via
        192.168.1.1), so mDNS/broadcast discovery cannot reach it; give it a
        DHCP reservation on the router so this stays valid.
      '';
    };

    users = mkOption {
      type = listOf str;
      default = [ "amin" ];
      description = "Users added to the lp and scanner groups.";
    };
  };

  config = mkIf cfg.enable {
    services.printing = {
      enable = true;
      # epson-escpr ships Epson-L3250_Series-epson-escpr-en.ppd; the printer
      # accepts its output (application/octet-stream) over IPP.  A fixed PPD,
      # unlike "everywhere", does not need the printer online at boot.
      drivers = [ pkgs.epson-escpr ];
    };

    hardware.printers = {
      ensurePrinters = [
        {
          name = "Epson_L3250";
          description = "EPSON L3250 Series";
          location = "Network";
          deviceUri = "ipp://${cfg.address}:631/ipp/print";
          model = "epson-inkjet-printer-escpr/Epson-L3250_Series-epson-escpr-en.ppd";
          ppdOptions.PageSize = "A4";
        }
      ];
      ensureDefaultPrinter = "Epson_L3250";
    };

    # The L3250 has no eSCL/AirScan or WSD; it only speaks Epson's own
    # network protocol (TCP 1865), which needs epsonscan2 and its non-free
    # network plugin.  Its broadcast search does not cross subnets, so the
    # scanner is listed in each user's ~/.epsonscan2/Network/epsonscan2.conf.
    hardware.sane = {
      enable = true;
      extraBackends = [
        (pkgs.epsonscan2.override { withNonFreePlugins = true; })
      ];
    };

    environment.systemPackages = [ pkgs.simple-scan ];

    systemd.tmpfiles.rules = concatMap (
      user:
      let
        home = config.users.users.${user}.home;
        group = config.users.users.${user}.group;
      in
      [
        "d ${home}/.epsonscan2 0755 ${user} ${group} -"
        "d ${home}/.epsonscan2/Network 0755 ${user} ${group} -"
        "L+ ${home}/.epsonscan2/Network/epsonscan2.conf - - - - ${epsonscanConf}"
      ]
    ) cfg.users;

    users.users = genAttrs cfg.users (_: {
      extraGroups = [
        "lp"
        "scanner"
      ];
    });
  };
}
