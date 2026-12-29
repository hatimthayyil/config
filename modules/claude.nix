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

      # The status line: project and thread, model, context, prompt cache, weekly limit against the time passed.
      status-line = pkgs.writeTextFile {
        name = "claude-status-line.jq";
        text = ''
          # A segment is its text and the columns it takes, or null when there is nothing to show.
          def seg($text): if $text == "" then null else { text: $text, columns: ($text | length) } end;
          def colour($code; $text): if $text == "" then "" else "\u001b[\($code)m" + $text + "\u001b[0m" end;
          def clean: explode | map(select(. > 31 and . != 127)) | implode;
          def clamp($low; $high): if . < $low then $low elif . > $high then $high else . end;

          # Dark up to `used`, medium from there up to `passed`, light after both, in the terminal's text
          # colour. When use is ahead of time, the cells from `passed` up to `used` are yellow or red.
          def bar($n; $used; $passed):
            def edge: . * $n / 100 | round | clamp(0; $n);
            [$used, $passed]
            | map(edge)
            | if $used > 0 and .[0] == 0 then [1, ([.[1], 1] | max)] else . end
            | . as [$u, $p]
            | "█" * ([$u, $p] | min)
              + colour(if $used - $passed > 10 then 31 else 33 end; "█" * ([$u - $p, 0] | max))
              + "▒" * ([$p - $u, 0] | max)
              + "░" * ($n - ([$u, $p] | max));

          now as $now
          | (.workspace.project_dir // "" | clean | split("/") | map(select(. != "")) | last // "") as $project
          # `ai` names a thread's sessions `<project>.<thread>`; a project's name holds no dot.
          | (.session_name // "" | clean | if test("^[\\w-]+\\.[\\w.-]+$") then .[index(".") + 1:] else "" end) as $thread
          | seg([.model.display_name, .effort.level] | map(select(.)) | join(" ") | clean) as $model
          | (.context_window
              | (.total_input_tokens // 0) as $tokens
              | (.context_window_size // 0) as $size
              | if $tokens == 0 then seg("ctx --")
                else "ctx \($tokens / 1000 | round)k" as $text
                  | if $size == 0 then seg($text)
                    else ($tokens * 100 / $size | round) as $pct
                      | seg($text + " (\($pct)%)")
                      | if $pct >= 50 then .text |= colour(if $pct >= 75 then 31 else 33 end; .) else . end
                    end
                end) as $ctx
          | (.prompt_cache
              | if . == null then null
                elif .warm != false and .expires_at > $now then seg("cache till " + (.expires_at | strflocaltime("%H:%M")))
                else seg("cache cold") end) as $cache
          | .rate_limits as $limits
          | ($limits.five_hour.used_percentage | if . then seg("5h \(round)%") else null end) as $five
          | $limits.seven_day.used_percentage as $used
          | ($limits.seven_day.resets_at | if . then 100 - (. - $now) / 6048 | clamp(0; 100) else null end) as $passed
          | (if $used then "\($used * 100 | round | . / 100)%" + if $passed then " / \($passed | round)%" else "" end else null end) as $figures

          | def name($thread): seg($project + if $project == "" or $thread == "" then "" else " · " end + $thread);
            def line($name; $model; $cache): [$name, $model, $ctx, $cache, $five, if $used then seg("week " + $figures) else null end];
            def spare: (($ENV.COLUMNS | tonumber? | select(. > 0)) // null) as $columns
              | if $columns then $columns - 1 - (map(select(.) | .columns + 3) | add) else null end;
            def with_bar($n): .[5].text = "week " + bar($n; $used; $passed // $used) + " " + $figures;

          # The first that fits. The bar takes the spare columns, from 10 to 40 of them.
          first(
            (line(name($thread); $model; $cache, null)
              | spare as $n
              | if $used == null then select($n == null or $n >= 0)
                elif $n == null then with_bar(20)
                else select($n > 10) | with_bar([$n - 1, 40] | min) end),
            (line(name($thread); $model; null)
              | spare as $n
              | if $n >= 0 then .
                else (($thread | length) + $n) as $keep | select($keep > 4) | .[0] = name($thread[:$keep - 1] + "…") end),
            (line(name(""); $model, null; null), line(null; null; null) | select(spare >= 0)),
            [$ctx]
          )
          | map(select(.) | .text) | join("   ")
        '';
        # Compile it, and run it on a session with no data yet.
        checkPhase = ''
          [ "$(echo null | ${lib.getExe pkgs.jq} -r -f "$target")" = "ctx --" ]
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
          # One jq process: every session runs this after each message.
          statusLine = {
            type = "command";
            command = "${lib.getExe pkgs.jq} -r -f ${status-line} 2>/dev/null";
          };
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
