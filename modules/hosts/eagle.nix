{
  config,
  inputs,
  ...
}:
{
  configurations.nixos.eagle.module = {
    imports =
      (with config.flake.modules.nixos; [
        # Core
        base
        containers
        package-management
        guest-systems
        secrets
        niks3-auto-upload

        # Hardware
        hardware-laptop
        hardware-lenovo-thinkpad-p52

        # Storage
        disko

        # Desktop environment
        desktop
        fonts
        theming

        # Shell and terminal
        shells
        terminals
        cli-utils

        # Development
        dev-software
        kache
        cuda
        dev-web
        dev-electronics
        dev-mechanical
        editors
        vscode
        version-control

        # Applications
        browsers
        gui-apps
        multimedia
        ai
        ai-tools
        pi
        claude
        codex
        agent-skills
        agents-md

        # Networking and security
        networking
        opensnitch
        ssh
        openssh
        security-keys

        # Tools
        tools-backups
        tools-secrets
        tools-research
        nix
        nixbuild
        writing

        # Study
        study-math
        study-linguistics
        shamela
        science
      ])
      ++ [
        inputs.hardware.nixosModules.lenovo-thinkpad-p52
        ../../hosts/eagle/hardware-configuration.nix
      ];

    boot.loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 7;
      };
      efi.canTouchEfiVariables = true;
    };

    services.niks3-auto-upload.serverUrl = "https://niks3.thayyil.workers.dev";

    networking.hostName = "eagle";
    networking.networkmanager.enable = true;

    time.timeZone = "Europe/London";

    i18n.defaultLocale = "en_GB.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "en_GB.UTF-8";
      LC_IDENTIFICATION = "en_GB.UTF-8";
      LC_MEASUREMENT = "en_GB.UTF-8";
      LC_MONETARY = "en_GB.UTF-8";
      LC_NAME = "en_GB.UTF-8";
      LC_NUMERIC = "en_GB.UTF-8";
      LC_PAPER = "en_GB.UTF-8";
      LC_TELEPHONE = "en_GB.UTF-8";
      LC_TIME = "en_GB.UTF-8";
    };

    console.keyMap = "uk";
    nixpkgs.hostPlatform = "x86_64-linux";
  };
}
