{
  config,
  inputs,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.claude =
    { pkgs, ... }:
    let
      llm-agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      environment.etc."claude-code/managed-settings.json" = {
        # A copy, not a symlink: Claude Code also watches a symlinked settings file's target directory, here /nix/store.
        mode = "0444";
        text = builtins.toJSON {
          extraKnownMarketplaces.ai.source = {
            source = "directory";
            path = "/home/hatim/.nix-profile/share/ai/plugins";
          };
          enabledPlugins."ai@ai" = true;
          appendPlugins = [ "ai@ai" ];
        };
      };

      # Same ageing as /tmp (systemd's tmp.conf: `q /tmp 1777 root root 10d`).
      systemd.tmpfiles.rules = [
        "d /hatimthayyil/tmp/claude 0700 ${owner.username} users 10d"
      ];

      home-manager.users.${owner.username} =
        { config, ... }:
        {
          home = {
            packages = [
              llm-agents.claude-code
              pkgs.clauth
            ];
            sessionVariables = {
              CLAUTH_NO_UPDATE = "1";
              CLAUDE_CODE_AUTO_CONNECT_IDE = "false";
              CLAUDE_CODE_TMPDIR = "/hatimthayyil/tmp/claude"; # off the nearly full root disk
            };
            file.".claude".source =
              config.lib.file.mkOutOfStoreSymlink "/home/hatim/code/config/home/hatim/claude";
          };
        };
    };
}
