# AGENTS.md

NixOS and home-manager configuration for host `eagle`.

## Commands
- `just build`: build the NixOS configuration, including home-manager.
- `just switch`: apply it. It asks for the sudo password.
- `just switch --update none`: apply it with the running system's input pins, ignoring `flake.lock`.
- `just switch --update <inputs>`: update the comma-separated inputs in `flake.lock`, then apply it with the running pins of every other input.
- `just clean`: clean the Nix store.
- `nix fmt`: format with nixfmt-tree.
- `nix eval .#nixosConfigurations.eagle.config.<path>`: inspect a config value.
- `nix build --no-link --print-out-paths '.#nixosConfigurations.eagle.config.home-manager.users.hatim.xdg.configFile."agents/AGENTS.md".source'`: build only the global agent instructions.

## Architecture: dendritic pattern
Every `.nix` file under `modules/` is a flake-parts module, auto-imported by `import-tree`; files prefixed `_` are excluded. Each module contributes to `flake.modules.nixos.<group>`, and `modules/hosts/eagle.nix` selects the groups. One file may set both NixOS and home-manager config.

```nix
{ config, ... }:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.<group> = { pkgs, ... }: {
    home-manager.users.${owner.username} = {
    };
  };
}
```

- `modules/infrastructure/`: flake-parts, configurations, home-manager wiring, meta.
- `modules/hosts/`: per-host group selection.
- `modules/hardware/`: hardware modules.
- `modules/*.nix`: one feature per file.
- `pkgs/`: local packages and the overlay.
- `home/hatim/`: app and agent directories, linked out of the store. The apps write to these files when the user changes a setting.

To add a feature: create `modules/<feature>.nix` and add its group to `modules/hosts/eagle.nix`. Nix sees only files that git tracks, so run `git add` on a new file before building. This is the one git write outside GitButler.

The global agent instructions are built from `modules/agents-md/*.md` by `modules/agents-md.nix` into `~/.config/agents/AGENTS.md`. `~/.claude/CLAUDE.md` and the other agents' instruction files link to the same build through `~/.config/agents/<agent>.md`. `~/.gemini/GEMINI.md` is installed straight from the build.

## Option sources
Before adding or changing `programs.*` or `services.*`, check the options in the local source trees:
- home-manager: `/hatimthayyil/code/nix.home-manager/`
- Nixpkgs: `/hatimthayyil/code/nixpkgs/`

## Style
- nixfmt-tree formatting.
- Nested attribute blocks, not flat `programs.foo.bar = ...;`.
- Declarative over imperative.
- Shell scripts follow shellcheck.

## Version control
- Land onto `main` with `but merge --no-ff <branch>`.
