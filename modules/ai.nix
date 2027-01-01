{
  config,
  inputs,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.ai =
    { pkgs, ... }:
    let
      llm-agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      services.open-webui = {
        enable = false;
        port = 11500;
      };

      services.n8n.enable = false;

      home-manager.users.${owner.username} =
        { config, ... }:
        {
          home.packages = with llm-agents; [
            # Agents
            antigravity-cli # Google Antigravity CLI (agy)
            antigravity-hub # Google Antigravity desktop app
            dsh
            gemini-cli
            grok # Grok Build, xAI coding agent (grok, agent, cursor-agent)
            kimi-code
            opencode
            reasonix
            t3code
            t3code-desktop
            zcode

            agent-browser # headless browser automation
            apm # agent package manager (Microsoft)
            ax # fetch, discover, extract web content
            beads # issue tracker
            claude-desktop
            ctx # coding session search
            git-ai # line-level AI attribution in Git Notes
            gitbutler # GitButler GUI
            herdr # terminal workspace manager
            herdr-app # herdr desktop app
            herdr-core # terminals the desktop app runs; provides hc
            jscpd # detect copy/paste duplication
            lean-ctx
            mindwalk
            openspec
            plannotator # browser based interactive planner
            tokscale
            trellis # engineering framework
            tuicr # diff review
            ralph-tui # Agent loop orchestrator
          ];

          # See agents/comments/modules/ai.nix.md.
          programs.git.settings.trace2 = {
            eventTarget = "af_unix:stream:${config.home.homeDirectory}/.git-ai/internal/daemon/trace2.sock";
            eventNesting = "0";
          };

          home.file = {
            # ai commits in ~/ai without the git CLI, so git-ai's untraced-commit fixup would write
            # attribution notes there. exclude_repositories matches remote URLs only, and ~/ai has
            # none. This glob matches the git dir and skips only the fixup.
            ".git-ai/config.json".text = builtins.toJSON {
              untraced_fixup_ignored_paths = [ "${config.home.homeDirectory}/ai/.git" ];
            };
            ".config/herdr".source =
              config.lib.file.mkOutOfStoreSymlink "/home/hatim/code/config/home/hatim/herdr";
            ".config/tuicr".source =
              config.lib.file.mkOutOfStoreSymlink "/home/hatim/code/config/home/hatim/tuicr";
          };

          programs.worktrunk.enable = true;
        };
    };
}
