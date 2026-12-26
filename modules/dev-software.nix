{
  config,
  inputs,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.dev-software =
    { pkgs, ... }:
    {
      # NixOS: dynamic linking for unpackaged binaries
      programs.nix-ld.enable = true;
      programs.nix-ld.libraries = with pkgs; [
        stdenv.cc.cc
        zlib
        libxcb
        libGL
        glib
        dbus
      ];

      systemd.tmpfiles.rules = [
        "d /hatimthayyil/cache 0755 ${owner.username} users -"
        "d /hatimthayyil/cache/uv 0755 ${owner.username} users -"
        "d /hatimthayyil/cache/npm 0755 ${owner.username} users -"
        "d /hatimthayyil/data 0755 ${owner.username} users -"
        "d /hatimthayyil/data/uv 0755 ${owner.username} users -"
      ];

      # HM: development tools and runtimes
      home-manager.users.${owner.username} =
        { config, ... }:
        {
          # uv's managed Pythons and tools live on the data disk. ~/.local/share/uv stays a
          # symlink so absolute interpreter paths in existing venvs and tool shims keep working.
          # HM refuses to replace a real directory.
          home.file.".local/share/uv".source = config.lib.file.mkOutOfStoreSymlink "/hatimthayyil/data/uv";

          programs = {
            direnv = {
              enable = true;
              nix-direnv.enable = true;
              enableBashIntegration = true;
              enableNushellIntegration = true;
              config.warn_timeout = "10m";
            };

            jq.enable = true;

            gh = {
              enable = true;
              extensions = [
                pkgs.gh-s
                pkgs.gh-i
                pkgs.gh-f
                pkgs.gh-poi
              ];
            };
            gh-dash.enable = true;

            mise = {
              enable = true;
              package = pkgs.mise;
            };

            devenv = {
              enable = true;
              package = pkgs.devenv;
              enableBashIntegration = true;
              enableNushellIntegration = false;
            };

            go.enable = true;
            uv = {
              enable = true;
              # Cache on /hatimthayyil: same filesystem as the .venvs, so uv hardlinks from it.
              settings.cache-dir = "/hatimthayyil/cache/uv";
            };
            npm = {
              enable = true;
              # Setting `settings` replaces the module default, so `prefix` is restated.
              # Global installs stay in ~/.npm; only the cache (_cacache, _npx, _logs) moves.
              settings = {
                prefix = "\${HOME}/.npm";
                cache = "/hatimthayyil/cache/npm";
              };
            };
            bun.enable = true;
            awscli.enable = true;
          };

          home.packages = [
            # Dev
            pkgs.gnumake
            pkgs.just
            pkgs.curl
            pkgs.curlie
            pkgs.http-nu
            pkgs.openssl
            pkgs.shellcheck
            # pkgs.secretspec # Included with devenv.
            pkgs.devbox
            pkgs.copier
            pkgs.mprocs
            pkgs.nix-playground

            # Databases
            pkgs.sqlite-interactive
            pkgs.sqlitebrowser
            pkgs.dolt

            # Remote repo management
            pkgs.ghorg
            pkgs.github-backup

            # Programming languages
            pkgs.rustycli
            pkgs.rustup
            pkgs.steel
            pkgs.clang
            pkgs.conda
            inputs.bend.packages.${pkgs.stdenv.hostPlatform.system}.default
            pkgs.cargo-seek

            # Misc
            pkgs.exercism
            pkgs.rusty-man

            # Docker
            pkgs.oxker
          ];
        };
    };
}
