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
    { lib, pkgs, ... }:
    let
      llm-agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

      # PreToolUse hook on the Agent tool: refuse a call that names no model.
      # Exempt: forks, which run on their parent's model, and the built-in types
      # whose definition sets a model of its own (claude-code-guide and web-fetch
      # use Haiku, statusline-setup uses Sonnet).
      require-subagent-model = pkgs.writeShellApplication {
        name = "require-subagent-model";
        runtimeInputs = [ pkgs.jq ];
        text = ''
          input=$(cat)
          model=$(jq -r '.tool_input.model // ""' <<<"$input")
          type=$(jq -r '.tool_input.subagent_type // ""' <<<"$input")

          if [ -n "$model" ]; then
            exit 0
          fi
          case "$type" in
            fork | claude-code-guide | web-fetch | statusline-setup) exit 0 ;;
          esac

          jq -n '{
            hookSpecificOutput: {
              hookEventName: "PreToolUse",
              permissionDecision: "deny",
              permissionDecisionReason: "This Agent call names no model. Call it again with `model` set to one of sonnet, opus, haiku or fable, chosen for the task. A fork needs none."
            }
          }'
        '';
      };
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
          # Remote Control makes Claude Code ask agents for a `Claude-Session: <link>` commit trailer. Commits carry two trailers only.
          attribution = {
            commit = "";
            sessionUrl = false;
          };
          # A subagent started without a model runs on Opus, not the session's model.
          env.CLAUDE_CODE_SUBAGENT_MODEL = "opus";
          hooks.PreToolUse = [
            {
              matcher = "Agent|Task"; # Task is the tool's old name
              hooks = [
                {
                  type = "command";
                  command = lib.getExe require-subagent-model;
                }
              ];
            }
          ];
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
              pkgs.sox # voice input: Claude Code records with sox's rec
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
