{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.default.printing;
in
{
  options.default.printing = with types; {
    enable = mkEnableOption "Epson L3250 network printer and scanner";

    users = mkOption {
      type = listOf str;
      default = [ "amin" ];
      description = "Users added to the lp and scanner groups.";
    };
  };

  config = mkIf cfg.enable {
    # The printer gets its address from DHCP, so it is reached by its mDNS
    # name ("EPSON L3250 Series") rather than an IP.  Avahi resolves that.
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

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
          deviceUri = "dnssd://EPSON%20L3250%20Series._ipp._tcp.local/?uuid=cfe92100-67c4-11d4-a45f-5805d93bef6d";
          model = "epson-inkjet-printer-escpr/Epson-L3250_Series-epson-escpr-en.ppd";
          ppdOptions.PageSize = "A4";
        }
      ];
      ensureDefaultPrinter = "Epson_L3250";
    };

    # The L3250 has no eSCL/AirScan or WSD; it only speaks Epson's own
    # network protocol (TCP 1865), which needs epsonscan2 and its non-free
    # network plugin.  epsonscan2 finds the scanner by broadcast.
    hardware.sane = {
      enable = true;
      extraBackends = [
        (pkgs.epsonscan2.override { withNonFreePlugins = true; })
      ];
    };

    environment.systemPackages = [ pkgs.simple-scan ];

    users.users = genAttrs cfg.users (_: {
      extraGroups = [
        "lp"
        "scanner"
      ];
    });
  };
}
