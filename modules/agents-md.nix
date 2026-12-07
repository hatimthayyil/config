{ config, ... }:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.agents-md = {
    home-manager.users.${owner.username} =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        parts = [
          ./agents-md/core.md
          ./agents-md/ai-tools.md
          ./agents-md/version-control.md
        ];
        gitUser = config.programs.git.settings.user;
        instructions = pkgs.runCommand "agent-instructions.md" { } ''
          sep=
          for part in ${lib.escapeShellArgs (map (part: "${part}") parts)}; do
            printf '%s' "$sep" >> $out
            cat "$part" >> $out
            sep=$'\n'
          done
          substituteInPlace "$out" --replace-fail @gitUser@ ${lib.escapeShellArg "${gitUser.name} <${gitUser.email}>"}
        '';
      in
      {
        xdg.configFile =
          lib.genAttrs
            [
              "agents/AGENTS.md"
              "agents/claude.md"
              "agents/codex.md"
              "agents/pi.md"
            ]
            (_: {
              source = instructions;
            });
        home.file.".gemini/GEMINI.md".source = instructions;
      };
  };
}
