# al-Maktaba al-Shamela: a library of Arabic and Islamic texts (pkgs/shamela).
{
  config,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.shamela =
    { pkgs, ... }:
    {
      systemd.tmpfiles.rules = [
        "d /hatimthayyil/shamela 0755 ${owner.username} users -"
      ];

      home-manager.users.${owner.username} =
        { config, ... }:
        {
          # The program's database and downloaded books live on the data disk. The package
          # looks in ~/.local/share/shamela. HM refuses to replace a real directory.
          home.file.".local/share/shamela".source =
            config.lib.file.mkOutOfStoreSymlink "/hatimthayyil/shamela";

          home.packages = [ pkgs.shamela ];
        };
    };
}
