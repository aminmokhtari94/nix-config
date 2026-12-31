# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = true;
  };

  fileSystems."/mnt/backup" = {
    device = "/dev/disk/by-uuid/f76361dc-2c6e-4f71-928f-13ab8a504513";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
    ];
  };

  fileSystems."/var/lib/docker" = {
    device = "/dev/disk/by-uuid/78a48736-9c99-4aa5-9b6d-f845bff08f6e";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
    ];
  };

  networking.networkmanager = {
    enable = true;
    plugins = with pkgs; [
      # networkmanager-fortisslvpn  # marked insecure (CVE-2026-91839); no Forti connections in use
      networkmanager-iodine
      networkmanager-l2tp
      networkmanager-openconnect
      networkmanager-openvpn
      # networkmanager-sstp  # marked insecure (CVE-2026-91838); no SSTP connections in use
      networkmanager-strongswan
      # networkmanager-vpnc  # marked insecure; no vpnc connections in use
    ];
  };

  services.resolved.enable = false;
  services.dnsmasq = {
    enable = true;

    settings = {
      address = [
        "/kiz.local/172.18.0.90"
      ];
      no-resolv = true;
      server = [
        "/cluster.local/10.96.0.10"
        "217.218.127.127"
        "217.218.155.155"
        "5.202.100.100"
        "8.8.8.8"
      ];
    };
  };

  networking.hosts = {
    "127.0.0.1" = [
      "api.anthropic.com"
      "claude.ai"
      "platform.claude.com"
      "downloads.claude.ai"
      "raw.githubusercontent.com"
      "storage.googleapis.com"
      "bridge.claudeusercontent.com"
      "*.claudeusercontent.com"
    ];
  };

  networking.extraHosts = ''
    172.16.100.205 k8s.c02.kiz.ir
    172.16.100.40 grafana.prometheus.cluster.local
    172.16.100.205 k8s.c02.kiz.ir

    172.16.100.49 redpanda-0
    172.16.100.56 redpanda-1
    172.16.100.57 redpanda-2
    172.16.100.49 lp-redpanda-0
    172.16.100.56 lp-redpanda-1
    172.16.100.57 lp-redpanda-2
  '';
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  # networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

  # Set your time zone.
  time.timeZone = "Asia/Tehran";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Enable the X11 windowing system.
  services.xserver = {
    enable = true;
    excludePackages = [ pkgs.xterm ];
    #videoDrivers = [ "nvidia" ];
    # Configure keymap in X11
    xkb = {
      layout = "us";
      variant = "";
    };
  };
  #services.desktopManager.plasma6.enable= true;
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  # Unattended boots (power loss) go straight into Hyprland so autostart apps
  # run; the session locks itself at start (lockOnStart in the home config)
  # and hypridle turns the monitors off.
  services.displayManager.autoLogin = {
    enable = true;
    user = "amin";
  };
  # "hyprland" or "niri"; both lock on start via their home-manager modules.
  services.displayManager.defaultSession = "hyprland";
  services.dbus.enable = true;
  programs.dconf.enable = true;

  # Secret Service (org.freedesktop.secrets) for apps that keep credentials in
  # the OS keychain; unlocked at login by SDDM's PAM stack.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  # needs to be install on NixOS Module
  # Without this, you may have issues with XDG Portals, or missing session files in your Display Manager.
  programs.hyprland.enable = true;
  programs.niri.enable = true;
  xdg.portal = {
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  programs.nix-ld.enable = true;

  environment.shells = [ pkgs.zsh ];
  environment.localBinInPath = true;
  programs.zsh.enable = true;

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # bluetoothd.  Needed by bluetoothctl, bleak and Chromium's Web Bluetooth —
  # attaching the HCI controller only registers it with the kernel; everything
  # above that talks to the daemon over D-Bus.
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  # This box has no Bluetooth radio.  The adapter is an ESP32-WROOM-32 running
  # ESP-IDF's controller_hci_uart_esp32, reached over a second CH340 wired to
  # UART1 (GPIO 5/18 data, 19/23 RTS/CTS — the controller requires flow
  # control).  udev tags it /dev/esp32-hci and starts this unit; the wiring and
  # the firmware are in ~/work/embedded/esp32-shell/README.md.
  #
  # hciattach, NOT btattach.  btattach sets the baud by ORing the B* constant
  # into c_cflag and never fills c_ispeed/c_ospeed, which glibc 2.42 now takes
  # the rate from, so the tty lands at "ispeed 19200 / ospeed 0" — B0, i.e.
  # hang up the line — at every speed including its own default.  The
  # controller then misses the kernel's automatic power-on right after
  # registration, and that open is what announces the index to the management
  # API: the adapter works for `hcitool lescan` (raw HCI socket) while
  # `bluetoothctl show` says "No default controller available" forever, and
  # restarting bluetoothd cannot fix it.  hciattach sets the speed with
  # cfsetospeed()/cfsetispeed() and is unaffected.  bluez 5.86 + glibc 2.42,
  # diagnosed 2026-09-09.
  systemd.services.esp32-hci = {
    description = "Attach the ESP32 HCI controller as a Bluetooth adapter";
    bindsTo = [ "dev-esp32\\x2dhci.device" ];
    after = [ "dev-esp32\\x2dhci.device" ];
    before = [ "bluetooth.service" ];
    serviceConfig = {
      # -n keeps it in the foreground for systemd.  "any" is the generic H4
      # profile — NULL init/post hooks, so no vendor commands get sent to a
      # controller that would not understand them.  No `hciconfig up` here:
      # once the index is announced, bluetoothd powers the adapter itself.
      ExecStart = "${pkgs.bluez}/bin/hciattach -n -s 921600 /dev/esp32-hci any 921600 flow";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  # Enable automatic garbage collection for store paths older than 7 days.
  nix.gc = {
    automatic = true;
    dates = "monthly";
    options = "--delete-older-than 7d";
  };

  # Enable automatic store optimization.
  # nix.optimise.automatic = true;

  users.users.amin = {
    isNormalUser = true;
    hashedPasswordFile = config.sops.secrets.amin-passwd.path;
    extraGroups = [
      "wheel"
      "docker"
      "dialout"
      "networkmanager"
    ]; # Enable ‘sudo’ for the user.
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAGlj5STbxgr0chPN3kzTPjSZYLBixUoEoBRWCwHqA8z amin@n550jv"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKsmJzyqZ3jvdz0C8AyMzkBwAXxcLAk12+P0+5Su1n/h phone_termius"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINby0+z+P0CzDer9jtyW6ppjTXwYV4g7pIum4MPsWkkZ phone_termux"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPNS3mrfcmerOvSvDkBWQDnz4N6pre99w4RQtOdNee47 amin@hp-elite"
    ];
  };

  # programs.firefox.enable = true;

  default.boot-splash.enable = true;

  default.v2ray = {
    enable = true;
  };

  default.netbird = {
    enable = false;
    ui.enable = true;
  };

  default.wireguard = {
    enable = true;
  };

  # Epson L3250 (Wi-Fi, DHCP) printer + scanner.
  default.printing.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    wget
    corkscrew
    pavucontrol
    pulseaudio
    alsa-utils

    dig
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  nix.settings.trusted-users = [ "amin" ];
  nix.extraOptions = ''
    extra-substituters = https://nix-community.cachix.org
    extra-trusted-public-keys = nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=

    extra-substituters = https://devenv.cachix.org
    extra-trusted-public-keys = devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=

    extra-substituters = https://hyprland.cachix.org
    extra-trusted-public-keys = hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=

  '';

  # List services that you want to enable:
  programs.ssh = {
    extraConfig = ''
      Host remote-work
        HostName 172.16.100.229
        User amin
        SendEnv TERM
        SetEnv TERM=xterm-256color
    '';
  };
  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
    settings.ClientAliveInterval = 30;
    settings.ClientAliveCountMax = 3;
    # I'll disable this once I can connect.
  };

  services.udev.extraRules = ''
    # Logic Analyzer
    SUBSYSTEM=="usb", ATTR{idVendor}=="0925", ATTR{idProduct}=="3881", MODE="0666"

    # Allow flashing the Quectel EC200U via QDloader without sudo.
    SUBSYSTEM=="usb", ATTR{idVendor}=="2c7c", ATTR{idProduct}=="0901", GROUP="dialout", MODE="0660"
    SUBSYSTEM=="usb", ATTR{idVendor}=="0525", ATTR{idProduct}=="a4a7", GROUP="dialout", MODE="0660"

    # The ESP32 BLE dongle's CH340.  Both it and the devkit's own CH340 are
    # 1a86:7523 with no serial number, so the USB port path is the only thing
    # that tells them apart -- move the cable to another socket and this stops
    # matching (check `udevadm info -a -n /dev/ttyUSBn | grep KERNELS`).
    SUBSYSTEM=="tty", ACTION=="add", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", KERNELS=="1-13:1.0", SYMLINK+="esp32-hci", TAG+="systemd", ENV{SYSTEMD_WANTS}+="esp32-hci.service"
  '';

  # networking.proxy.default = "http://localhost:2080";
  # networking.proxy.noProxy =
  #   "127.0.0.1,::1,localhost,192.168.1.0/24,192.168.111.0/24,172.16.100.0/24";

  networking.firewall.enable = false;
  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [
    22
    2080
    2081
    3000
    8081
    8443
    27017
    5201
    5202
    # Fonoster (SIP signaling + dashboard/API via Envoy)
    5060
    5061
    5062
    5063
    8449
    9080
  ];
  # Fonoster SIP (UDP) + RTPEngine media range
  networking.firewall.allowedUDPPorts = [
    5060
  ];
  networking.firewall.allowedUDPPortRanges = [
    {
      from = 10000;
      to = 10100;
    }
  ];
  #networking.enableIPv4Forwarding = true;
  networking.nat = {
    enable = true;
    externalInterface = "wg-rs";
    internalInterfaces = [ "eno1" ];
  };
  # networking.nftables.enable = true;
  # networking.nftables.ruleset = ''
  #   table inet filter {
  #     chain forward {
  #       type filter hook forward priority 0;
  #       policy drop;  # Default deny forwarding
  #       iifname "eno1" oifname "wg-rs" accept;
  #       iifname "wg-rs" oifname "eno1" accept;
  #     }
  #   }
  #   table ip nat {
  #     chain postrouting {
  #       type nat hook postrouting priority 100;
  #       oifname "wg-rs" masquerade;
  #     }
  #   }
  # '';

  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.11"; # Did you read the comment?

}
