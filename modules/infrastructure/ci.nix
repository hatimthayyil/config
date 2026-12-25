{
  lib,
  config,
  inputs,
  ...
}:
let
  inherit (config.ci) refused;
  input = lib.types.enum (builtins.attrNames inputs);
in
{
  options.ci.refused = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = ''
      Packages whose site refuses downloads from CI. CI leaves them out of the
      system it builds and does not update them, so both happen on eagle.
    '';
  };

  options.ci.updates = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          inputs = lib.mkOption {
            type = lib.types.listOf input;
            default = [ ];
            description = "Inputs to update; empty updates every input and every pinned package without its own update.";
          };
          trigger = lib.mkOption {
            type = lib.types.nullOr input;
            default = null;
            description = "Input whose locked revision must move for the update to build and commit.";
          };
          package = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = ''
              Pinned package to update with its updateScript, instead of inputs.
              Its version must move for the update to build and commit, and only
              the package is built.
            '';
          };
        };
      }
    );
  };

  config = {
    ci.updates = {
      all.trigger = "nixpkgs";
      fast = {
        inputs = [ "llm-agents" ];
        trigger = "llm-agents";
      };
    };

    # shamela.ws answers 403 to GitHub's runners and to nixbuild.net.
    ci.refused = [ "shamela" ];

    flake.ci = {
      inherit (config.ci) updates;

      # eagle, with an empty package in place of each refused one.
      system =
        (config.flake.nixosConfigurations.eagle.extendModules {
          modules = [
            {
              nixpkgs.overlays = lib.mkAfter [
                (_final: prev: lib.genAttrs refused (_: prev.emptyDirectory))
              ];
            }
          ];
        }).config.system.build.toplevel;
    };
  };
}
