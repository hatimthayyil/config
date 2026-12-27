{ inputs }:
_final: prev: {
  # Firefox CSS Hacks:
  firefox-csshacks = prev.callPackage ./firefox-csshacks.nix { inherit inputs; };
  zed-preview = prev.callPackage ./zed-preview.nix { };
  clauth = prev.callPackage ./clauth/package.nix { };
  shamela = prev.callPackage ./shamela/package.nix { };
  tashkeel-kitab = prev.callPackage ./tashkeel-kitab/package.nix { };
}
