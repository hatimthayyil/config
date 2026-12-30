{
  config,
  ...
}:
let
  inherit (config) owner;
in
{
  flake.modules.nixos.fonts =
    { pkgs, ... }:
    {
      home-manager.users.${owner.username} = {
        fonts.fontconfig = {
          enable = true;

          # Tashkeel Kitab displays guessed harakat, so it is for use by name and
          # must not be a fallback for Arabic text. The scan rule ranks it below
          # other fonts. It is not in home.packages: the profile's prebuilt font
          # cache is made without these rules and would skip them.
          # Run `fc-cache -f` after changing the rule, as the cache keeps the old one.
          configFile.tashkeel-kitab = {
            enable = true;
            text = ''
              <?xml version="1.0"?>
              <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
              <fontconfig>
                <dir>${pkgs.tashkeel-kitab}/share/fonts</dir>
                <match target="scan">
                  <test name="family">
                    <string>Tashkeel Kitab</string>
                  </test>
                  <!-- Claim Arabic only, so it does not win for other locales. -->
                  <edit name="lang" mode="assign">
                    <langset>
                      <string>ar</string>
                    </langset>
                  </edit>
                  <!-- Lose ties between fonts that have the same character. -->
                  <edit name="fontversion" mode="assign">
                    <int>0</int>
                  </edit>
                </match>
              </fontconfig>
            '';
          };
        };

        home.packages = with pkgs; [
          nerd-fonts.symbols-only
        ];
      };
    };
}
