{
  lib,
  stdenvNoCC,
  lua5_5,
}:

# Lua addon for fcitx5-lua (add both to i18n.inputMethod.fcitx5.addons): Left Alt+a/o/u/s
# types ä/ö/ü/ß while the "German (US)" input method is active.
stdenvNoCC.mkDerivation {
  pname = "fcitx5-umlauts";
  version = "1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./umlauts.conf
      ./umlauts.lua
      ./test.lua
    ];
  };

  doCheck = true;
  nativeCheckInputs = [ lua5_5 ];
  # Key handling against a stub of the fcitx5-lua API (same Lua as fcitx5-lua).
  checkPhase = ''
    runHook preCheck
    lua test.lua umlauts.lua
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -Dm644 umlauts.conf $out/share/fcitx5/addon/umlauts.conf
    install -Dm644 umlauts.lua $out/share/fcitx5/lua/umlauts/umlauts.lua
    runHook postInstall
  '';

  meta = {
    description = "Fcitx5 addon: German umlauts on Left Alt with the US layout";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
