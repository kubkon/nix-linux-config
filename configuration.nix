# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  lib,
  zed-nightly,
  kache,
  tracy,
  superluminal,
  delta,
  delta-trunk,
  amp-app,
  ...
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  kachePackage = kache.packages.${system}.default;
  superluminalPackage = superluminal.packages.${system}.default;
  deltaTrunk = delta-trunk.packages.${system}.delta-trunk.override {
    withClaudeAgent = true;
  };
  deltaPackage = delta.packages.${system}.delta;
  ampDesktop = amp-app.packages.${system}.default;
in
{
  imports = [
    ./hardware-configuration.nix
    ./modules/yubikey.nix
  ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    trusted-users = [ "kubkon" ];

    substituters = [
      "https://zed.cachix.org"
      "https://cache.nixos.org"
    ];

    trusted-public-keys = [
      "zed.cachix.org-1:/pHQ6dpMsAZk2DiP4WCL0p9YDNKWj2Q5FL20bNmw1cU="
    ];
  };

  nixpkgs.config = {
    allowUnfree = true;
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest.extend (
    _final: prev: {
      # nixpkgs now signs every kernel module with kmodigest and the modules
      # aggregator expects a `<module>.ko.cer` next to every `.ko`
      # (https://github.com/NixOS/nixpkgs/issues/575192). framework-laptop-kmod
      # (pulled in by nixos-hardware's framework module) installs the `.ko` by
      # hand and so never produces one. This replicates the upstream fix,
      # https://github.com/NixOS/nixpkgs/pull/575818, which has not reached
      # nixos-unstable yet. Remove once it has.
      framework-laptop-kmod = prev.framework-laptop-kmod.overrideAttrs (old: {
        makeFlags = old.makeFlags ++ [
          "INSTALL_MOD_PATH=${placeholder "out"}"
          "INSTALL_MOD_DIR=extra"
          "DEPMOD=true"
        ];
        installPhase = null;
        installTargets = [ "modules_install" ];
      });
    }
  );

  boot.kernel.sysctl = {
    "kernel.perf_event_paranoid" = -1;
    "kernel.kptr_restrict" = 0;
  };

  boot.binfmt.emulatedSystems = [
    "aarch64-linux"
    "riscv64-linux"
  ];

  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
        FastConnectable = true;
      };
      Policy = {
        AutoEnable = true;
      };
    };
  };

  # Disable power-profiles-daemon (conflicts with auto-cpufreq)
  services.power-profiles-daemon.enable = false;

  # Power saving and management
  services.auto-cpufreq.enable = true;
  services.auto-cpufreq.settings = {
    battery = {
      governor = "powersave";
      turbo = "never";
    };
    charger = {
      governor = "performance";
      turbo = "auto";
    };
  };

  # Enable graphics
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  networking.hostName = "ichimaru"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.firewall.trustedInterfaces = [ "virbr0" ];

  # Set your time zone.
  time.timeZone = "Europe/Warsaw";

  # Select internationalisation properties.
  console.keyMap = "colemak";

  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pl_PL.UTF-8";
    LC_IDENTIFICATION = "pl_PL.UTF-8";
    LC_MEASUREMENT = "pl_PL.UTF-8";
    LC_MONETARY = "pl_PL.UTF-8";
    LC_NAME = "pl_PL.UTF-8";
    LC_NUMERIC = "pl_PL.UTF-8";
    LC_PAPER = "pl_PL.UTF-8";
    LC_TELEPHONE = "pl_PL.UTF-8";
    LC_TIME = "pl_PL.UTF-8";
  };

  programs.niri = {
    enable = true;
    package = pkgs.niri-unstable;
  };
  niri-flake.cache.enable = true;
  services.displayManager.defaultSession = "niri";

  stylix = {
    enable = true;
    autoEnable = true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/tokyo-night-dark.yaml";

    fonts = {
      serif = {
        package = pkgs.nerd-fonts.monaspace;
        name = "MonaspiceXe Nerd Font";
      };
      sansSerif = {
        package = pkgs.nerd-fonts.monaspace;
        name = "MonaspiceNe Nerd Font";
      };
      monospace = {
        package = pkgs.nerd-fonts.monaspace;
        name = "MonaspiceKr Nerd Font";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };

      sizes = {
        applications = 11;
        terminal = 11;
        popups = 11;
        desktop = 11;
      };
    };
  };

  services.udev.extraHwdb = ''
    evdev:input:b0011v0001p0001eAB83*
      KEYBOARD_KEY_3a=esc
  '';

  # Enable CUPS to print documents.
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
  };
  hardware.sane.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.xserver.xkb = {
    layout = "us,us";
    variant = "colemak,";
    options = "grp:win_space_toggle";
  };

  services.displayManager.gdm.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.polkit = {
    enable = true;
    enablePkexecWrapper = true;
  };

  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "PolicyKit authentication agent";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
    };
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  services.fwupd.enable = true;
  services.fprintd.enable = false;
  services.logind = {
    lidSwitch = "suspend";
    lidSwitchExternalPower = "suspend";
    lidSwitchDocked = "ignore";
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  services.dbus.packages = [ pkgs.nautilus ];

  services.gvfs = {
    enable = true;
    package = lib.mkForce pkgs.gnome.gvfs;
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
    config = {
      common = {
        default = [ "gtk" ];
      };
      niri = {
        default = [
          "gtk"
          "gnome"
        ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
      };
    };
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.kubkon = {
    isNormalUser = true;
    useDefaultShell = true;
    description = "Jakub Konka";
    extraGroups = [
      "networkmanager"
      "wheel"
      "audio"
      "libvirtd"
      "video"
      "docker"
      "scanner"
      "lp"
    ];
    packages = with pkgs; [
    ];
  };
  users.groups.libvirtd.members = [ "kubkon" ];
  users.defaultUserShell = pkgs.fish;

  programs.firefox.enable = true;
  programs.thunderbird.enable = true;
  programs.fish.enable = true;
  programs.virt-manager.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    ghostty
    chromium
    helix
    htop
    btop
    gdb
    zed-nightly.packages.${system}.default
    kachePackage
    tracy.packages.${system}.default
    superluminalPackage
    deltaTrunk
    deltaPackage
    perf
    samply
    mold
    sentry-cli
    qemu
    nautilus
    pavucontrol
    gnome-keyring
    xwayland-satellite # xwayland support
    obs-studio
    mullvad-vpn
    ripgrep
    python3
    gh
    bubblewrap
    cmark
    mangohud
    amdgpu_top
    nodejs
    comma
    claude-code
    amp-cli
    ampDesktop
    simple-scan
  ];
  environment.variables = {
    EDITOR = "hx";
    CARGO_BUILD_JOBS = 12;
    XDG_CURRENT_DESKTOP = "niri";
    XDG_SESSION_TYPE = "wayland";
    XDG_SESSION_DESKTOP = "niri";
  };
  environment.sessionVariables = {
    RUSTC_WRAPPER = "${kachePackage}/bin/kache";
    PATH = [ "${kachePackage}/shims" ];
  };

  virtualisation = {
    libvirtd.enable = true;
    spiceUSBRedirection.enable = true;
    docker.enable = true;
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    font-awesome
    source-code-pro
    powerline-fonts
    nerd-fonts.monaspace
  ];
  fonts.fontconfig.useEmbeddedBitmaps = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;
  services.mullvad-vpn.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
