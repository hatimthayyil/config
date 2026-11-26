{
  config,
  inputs,
  ...
}:
let
  inherit (config) owner;
in
{
  perSystem =
    { system, ... }:
    let
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ config.flake.overlays.default ];
      };
    in
    {
      packages.zed-preview = pkgs.zed-preview;
    };

  flake.modules.nixos.editors =
    { pkgs, ... }:
    {
      home-manager.users.${owner.username} =
        { config, lib, ... }:
        let
          editor = pkgs.writeShellScript "editor" ''exec ${lib.getExe' config.services.emacs.package "emacsclient"} --create-frame "$@"'';
        in
        {
          imports = [ inputs.emx.homeModules.default ];

          home.sessionVariables = {
            EDITOR = editor;
            VISUAL = editor;
          };

          programs.info.enable = true;

          programs.emx = {
            enable = true;
            src = "${config.home.homeDirectory}/code/emx";
          };

          services.emacs = {
            enable = true;
          };

          programs.obsidian = {
            enable = true;
          };

          programs.nvf = {
            enable = true;
            settings.vim = {
              viAlias = false;
              vimAlias = true;
              searchCase = "smart";
              undoFile.enable = true;

              theme = {
                enable = true;
                name = "tokyonight";
                style = "night";
              };

              lsp = {
                enable = true;
                formatOnSave = true;
                inlayHints.enable = true;
                trouble.enable = true;
                lspkind.enable = true;
                lightbulb.enable = true;
                mappings = {
                  goToDefinition = "gd";
                  goToDeclaration = "gD";
                  goToType = "gy";
                  listImplementations = "gi";
                  listReferences = "gr";
                  hover = "K";
                  renameSymbol = "<leader>r";
                  codeAction = "<leader>a";
                  nextDiagnostic = "]d";
                  previousDiagnostic = "[d";
                };
                presets.tailwindcss-language-server.enable = true;
              };

              languages = {
                enableFormat = true;
                enableTreesitter = true;
                enableExtraDiagnostics = true;
                nix.enable = true;
                lua.enable = true;
                bash.enable = true;
                python.enable = true;
                go.enable = true;
                rust.enable = true;
                typescript.enable = true;
                html.enable = true;
                css.enable = true;
                svelte.enable = true;
                markdown.enable = true;
                json.enable = true;
                toml.enable = true;
                yaml.enable = true;
                sql.enable = true;
                typst.enable = true;
              };

              autocomplete.blink-cmp = {
                enable = true;
                friendly-snippets.enable = true;
                setupOpts = {
                  completion.documentation.auto_show = true;
                  fuzzy = {
                    implementation = "prefer_rust";
                    prebuilt_binaries.download = false;
                  };
                };
              };

              snippets.luasnip.enable = true;
              treesitter.context.enable = true;

              fzf-lua = {
                enable = true;
                profile = "fzf-native";
              };

              statusline.lualine.enable = true;
              filetree.neo-tree.enable = true;
              git.gitsigns.enable = true;

              terminal.toggleterm = {
                enable = true;
                lazygit.enable = true;
              };

              binds.whichKey = {
                enable = true;
                setupOpts.preset = "helix";
              };
              autopairs.nvim-autopairs.enable = true;
              comments.comment-nvim.enable = true;
              utility.surround.enable = true;

              visuals = {
                nvim-web-devicons.enable = true;
                indent-blankline.enable = true;
              };

              ui.borders.enable = true;

              clipboard = {
                enable = true;
                registers = "unnamedplus";
                providers.wl-copy.enable = true;
              };

              extraPlugins.vim-tmux-navigator = {
                package = pkgs.vimPlugins.vim-tmux-navigator;
              };

              globals.tmux_navigator_no_mappings = 1;

              options = {
                signcolumn = "yes";
                cursorline = true;
                scrolloff = 8;
                wrap = false;
                splitright = true;
                splitbelow = true;
                shiftwidth = 2;
                tabstop = 2;
              };

              # Pane navigation (M-hjkl, seamless with tmux)
              # Helix-style space menu
              keymaps = [
                {
                  mode = "n";
                  key = "<M-h>";
                  action = "<cmd>TmuxNavigateLeft<CR>";
                  desc = "Navigate left";
                }
                {
                  mode = "n";
                  key = "<M-j>";
                  action = "<cmd>TmuxNavigateDown<CR>";
                  desc = "Navigate down";
                }
                {
                  mode = "n";
                  key = "<M-k>";
                  action = "<cmd>TmuxNavigateUp<CR>";
                  desc = "Navigate up";
                }
                {
                  mode = "n";
                  key = "<M-l>";
                  action = "<cmd>TmuxNavigateRight<CR>";
                  desc = "Navigate right";
                }
                {
                  mode = "n";
                  key = "<leader>f";
                  action = "<cmd>FzfLua files<CR>";
                  desc = "Find files";
                }
                {
                  mode = "n";
                  key = "<leader>/";
                  action = "<cmd>FzfLua live_grep<CR>";
                  desc = "Live grep";
                }
                {
                  mode = "n";
                  key = "<leader>b";
                  action = "<cmd>FzfLua buffers<CR>";
                  desc = "Buffers";
                }
                {
                  mode = "n";
                  key = "<leader>g";
                  action = "<cmd>FzfLua git_status<CR>";
                  desc = "Git status";
                }
                {
                  mode = "n";
                  key = "<leader>s";
                  action = "<cmd>FzfLua lsp_document_symbols<CR>";
                  desc = "Document symbols";
                }
                {
                  mode = "n";
                  key = "<leader>S";
                  action = "<cmd>FzfLua lsp_workspace_symbols<CR>";
                  desc = "Workspace symbols";
                }
                {
                  mode = "n";
                  key = "<leader>d";
                  action = "<cmd>FzfLua diagnostics_document<CR>";
                  desc = "Document diagnostics";
                }
                {
                  mode = "n";
                  key = "<leader>D";
                  action = "<cmd>FzfLua diagnostics_workspace<CR>";
                  desc = "Workspace diagnostics";
                }
                {
                  mode = "n";
                  key = "<leader>'";
                  action = "<cmd>FzfLua resume<CR>";
                  desc = "Resume last picker";
                }
                {
                  mode = "n";
                  key = "<leader>?";
                  action = "<cmd>FzfLua commands<CR>";
                  desc = "Command palette";
                }
                {
                  mode = "n";
                  key = "<leader>j";
                  action = "<cmd>FzfLua jumps<CR>";
                  desc = "Jumplist";
                }
              ];
            };
          };

          programs.zed-editor = {
            enable = true;
            package = pkgs.zed-preview;
            extensions = [
              "codebook"

              # Language Servers
              "make"
              "just"
              "helm"
              "beancount"
              "dockerfile"
              "docker-compose"
              "nix"
              "sql"
              "toml"
              "typst"
              "html"
              "svelte"
              "latex"
              "racket"

              # Snippets
              "html-snippets"

              # Agent Servers
              "opencode"

              # MCPs
              "mcp-server-context7"
              "mcp-server-puppeteer"
              "mcp-server-github"
              "mcp-server-gitlab"
              "mcp-server-sequential-thinking"
              "serena-context-server"
              "postgres-context-server"
              "chrome-devtools-mcp"
              "svelte-mcp"
              "mcp-server-figma"
              "shadcn-mcp"
              "arch-mcp"
              "mcp-server-repomix"

              # Themes
              "catppuccin"
              "vercel-theme"
              "v0-theme"
              "dogi"
              "the-dark-side"
              "modus-themes"
              "monokai-pro-ce"
              "vscode-monokai-charcoal"
            ];
            extraPackages = [
              pkgs.repomix
              pkgs.mcp-nixos
            ];
            userSettings = {
              context_servers = {
                nixos = {
                  command = "nix";
                  args = [
                    "run"
                    "github:utensils/mcp-nixos"
                    "--"
                  ];
                };
              };
            };
          };

          programs.neovim.enable = false;
          programs.helix = {
            enable = true;
            package = inputs.helix.packages.${pkgs.stdenv.hostPlatform.system}.default;
            settings = {
              theme = {
                dark = "gruvbox_dark_hard";
                light = "gruvbox_light_hard";
                fallback = "gruvbox_light_hard";
              };
              editor = {
                line-number = "relative";
                cursorline = true;
                scrolloff = 8;
                color-modes = true;
                auto-format = true;
                popup-border = "all";
                bufferline = "multiple";
                end-of-line-diagnostics = "hint";
                cursor-shape = {
                  normal = "block";
                  insert = "bar";
                  select = "underline";
                };
                lsp.display-inlay-hints = true;
                auto-save.focus-lost = true;
                soft-wrap.enable = true;
                inline-diagnostics = {
                  cursor-line = "warning";
                  other-lines = "disable";
                };
              };
              keys.normal.space = {
                # The paste goes onto a freshly opened line. Clipboard text ending
                # in a newline pastes as whole lines above it and leaves it empty;
                # text without one fills it. extend_line_below takes in that
                # empty line, and sed drops it before quoting.
                q = [
                  "open_above"
                  "normal_mode"
                  "paste_clipboard_before"
                  "extend_line_below"
                  ":pipe sed '\${/^$/d;};s/^/> /'"
                ];
                ">" = [
                  "extend_to_line_bounds"
                  ":pipe sed 's/^/> /'"
                ];
              };
            };
          };

          home.packages = [
            pkgs.lldb
            pkgs.texliveFull
            pkgs.texmacs
            pkgs.lyx
            pkgs.leo-editor
            pkgs.kibi
          ];
        };
    };
}
