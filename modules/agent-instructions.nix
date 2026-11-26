{ config, ... }:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.agent-instructions = {
    home-manager.users.${owner.username} =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        gitbutler = config.programs.gitbutler;
        parts = [
          ./agent-instructions/core.md
          ./agent-instructions/memory.md
        ]
        ++ lib.optionals gitbutler.enable [
          ./agent-instructions/gitbutler.md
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
      };
  };
}
