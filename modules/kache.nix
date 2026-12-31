{ config, ... }:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.kache =
    { pkgs, ... }:
    {
      # Where kache keeps its cache on this machine and how large it may grow. A project can set its
      # own place. Projects that share this cache share its daemon, whose size limit applies to all.
      # The projects bring kache itself.
      environment.etc."kache/config.toml".source =
        (pkgs.formats.toml { }).generate "kache-host-config.toml"
          {
            cache = {
              local_store = "/hatimthayyil/cache/kache";
              local_max_size = "20GiB";

              # Clean up target directories, which local_max_size does not cover.
              # Remove incremental compiler state unused for 3 days instead of 30. Compiled units
              # would go too, but on a noatime volume such as /hatimthayyil kache keeps them.
              auto_clean_unused_units_days = 3;
              # Keep 3 builds of each test binary, program, example and bench. Off by default.
              auto_clean_superseded_executables = 3;
              # Remove whole target directories unused for 14 days. Off by default.
              auto_clean_idle_targets_days = 14;

              # Keep build state from being copied between checkouts.
              # A new target directory gets its dependencies from the cache as they compile,
              # not copied up front from another checkout.
              seed_new_targets = false;
              # Do not import or keep incremental compiler state. The kept sessions are
              # outside local_max_size.
              seed_incremental = false;
            };
          };

      # 0700 keeps the mode the existing cache has: the folder holds build outputs.
      systemd.tmpfiles.rules = [
        "d /hatimthayyil/cache/kache 0700 ${owner.username} users -"
      ];
    };
}
