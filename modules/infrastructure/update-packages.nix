{ inputs, config, ... }:
let
  inherit (config.ci) refused updates;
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

      inherit (pkgs) lib;

      localPackages = import ../../pkgs/overlay.nix { inherit inputs; } pkgs pkgs;

      updatable = lib.filterAttrs (_: p: lib.isDerivation p && p ? updateScript) localPackages;

      updatedAlone = lib.catAttrs "package" (lib.attrValues updates);

      invoke =
        name: package:
        let
          command = lib.toList (package.updateScript.command or package.updateScript);
        in
        ''
          ${name})
            echo "==> ${name} ${package.version or ""}"
            ${lib.escapeShellArgs (map toString command)} ${lib.escapeShellArg name}
            ;;
        '';
    in
    {
      # Updates the named packages, or without a name every one that is neither
      # refused in CI nor has its own entry in ci.updates.
      packages.update-packages = pkgs.writeShellApplication {
        name = "update-packages";
        runtimeInputs = [
          pkgs.nix
          pkgs.git
        ];
        text = ''
          if (($# == 0)); then
            set -- ${
              lib.escapeShellArgs (lib.subtractLists (updatedAlone ++ refused) (lib.attrNames updatable))
            }
          fi
          for name in "$@"; do
            case $name in
              ${lib.concatStrings (lib.mapAttrsToList invoke updatable)}
              *)
                echo "error: no update script for $name" >&2
                exit 1
                ;;
            esac
          done
        '';
      };
    };
}
