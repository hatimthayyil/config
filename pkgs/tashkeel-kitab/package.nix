{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation {
  pname = "tashkeel-kitab";
  version = "2.2";

  # Upstream has no tags or releases, so pin the commit of the v2.2 release.
  src = fetchurl {
    url = "https://raw.githubusercontent.com/ieasybooks/tashkeel-kitab/ece00d3f8ca48e84d9b3be7f224bd1870c348450/dist/TashkeelKitab.ttf";
    hash = "sha256-/K/6YTFgRwSzgo9L61UxIWJaVIZDh9jfQMyULNsEDFw=";
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm444 $src $out/share/fonts/truetype/TashkeelKitab.ttf
    runHook postInstall
  '';

  meta = {
    description = "Kitab-based Arabic font that displays guessed harakat on unvowelled text";
    homepage = "https://tashkeel-kitab.ieasybooks.com/";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
}
