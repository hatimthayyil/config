{
  config,
  inputs,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.ai-tools = {
    home-manager.users.${owner.username} =
      { config, lib, ... }:
      {
        imports = [ inputs.ai-tools.homeModules.default ];

        programs.ai-tools.enable = true;
        services.ai-tools.backup.enable = true;

        # Carapace has no `ai` completer; bridge to the fish completion the package installs.
        xdg.configFile."carapace/specs/ai.yaml" = lib.mkIf config.programs.carapace.enable {
          text = ''
            name: ai
            description: AI workflow tools
            parsing: disabled
            completion:
              positionalany: ["$carapace.bridge.Fish([ai])"]
          '';
        };
      };
  };
}
