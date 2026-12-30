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
            };
          };

      # 0700 keeps the mode the existing cache has: the folder holds build outputs.
      systemd.tmpfiles.rules = [
        "d /hatimthayyil/cache/kache 0700 ${owner.username} users -"
      ];
    };
}
