{
  lib,
  config,
  inputs,
  ...
}:
let
  input = lib.types.enum (builtins.attrNames inputs);
in
{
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
      # Separate from `all`, so that neither holds the other back.
      shamela.package = "shamela";
    };

    flake.ci = {
      inherit (config.ci) updates;
    };
  };
}
