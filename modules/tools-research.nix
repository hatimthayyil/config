{
  config,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.tools-research =
    { pkgs, ... }:
    {
      home-manager.users.${owner.username} =
        { config, ... }:
        {
          # ~/Zotero is a symlink to the data disk. HM refuses to replace a real directory.
          # The Zotero profile's extensions.zotero.dataDir stays /home/hatim/Zotero.
          home.file."Zotero".source = config.lib.file.mkOutOfStoreSymlink "/hatimthayyil/zotero";

          home.packages = [
            pkgs.zotero
            pkgs.qnotero
            pkgs.monolith
            pkgs.suckit
            pkgs.xdot
            pkgs.gephi
            pkgs.cytoscape
            # pkgs.neo4j
            pkgs.surrealist
            # pkgs.openrefine
            # pkgs.datasette  # dropped: asgi-csrf dep is broken upstream (simonw/asgi-csrf#38)
            pkgs.wiki-tui
          ];
        };
    };
}
