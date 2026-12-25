{
  config,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.tools-backups =
    { pkgs, ... }:
    {
      systemd.tmpfiles.rules = [
        "d /hatimthayyil/nextcloud 0755 ${owner.username} users -"
      ];

      home-manager.users.${owner.username} =
        { config, ... }:
        {
          services = {
            syncthing.enable = true;
            nextcloud-client.enable = true;
          };

          # The sync folder lives on the data disk. The client's localPath
          # (~/.config/Nextcloud/nextcloud.cfg) points at /hatimthayyil/nextcloud directly.
          # ~/Nextcloud stays as a symlink so old paths keep resolving. HM refuses to replace a real directory.
          home.file."Nextcloud".source = config.lib.file.mkOutOfStoreSymlink "/hatimthayyil/nextcloud";

          home.packages = [
            pkgs.filen-desktop
            pkgs.filen-cli
          ];
        };
    };
}
