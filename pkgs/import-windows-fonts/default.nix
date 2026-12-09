{
  lib,
  writeShellApplication,
  coreutils,
  diffutils,
  findutils,
  fontconfig,
  udisks,
  util-linux,
}:

writeShellApplication {
  name = "import-windows-fonts";
  runtimeInputs = [
    coreutils
    diffutils
    findutils
    fontconfig.bin
    udisks
    util-linux
  ];
  text = builtins.readFile ./import-windows-fonts.sh;
  meta = {
    description = "Copy a locally licensed Windows font collection into ~/.local/share/fonts/windows";
    platforms = lib.platforms.linux;
  };
}
