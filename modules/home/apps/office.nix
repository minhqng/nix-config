{
  osConfig,
  pkgs,
  ...
}:

let
  # ONLYOFFICE bundles its own Qt (xcb only) whose input-context plugins are just IBus and
  # compose: no fcitx plugin, and Qt has no XIM. fcitx5 serves the IBus protocol
  # (ibusfrontend addon), so ONLYOFFICE is started with QT_IM_MODULE=ibus to reach Lotus.
  # The user-level desktop entry shadows the system one.
  #
  # (Zoom needs nothing: its bundled Qt ships the fcitx5 plugin, which the session-wide
  # QT_IM_MODULE=fcitx selects.)
  #
  # The exact package the NixOS module installs (same override => same store path), so no
  # second ONLYOFFICE build is pulled in just for its desktop file.
  onlyoffice = osConfig.programs.onlyoffice.package.override {
    inherit (osConfig.programs.onlyoffice) extraFontPackages;
  };

  onlyofficeDesktop = pkgs.runCommand "onlyoffice-desktopeditors-ibus.desktop" { } ''
    sed -E 's|^Exec=[^ ]*/onlyoffice-desktopeditors|Exec=env QT_IM_MODULE=ibus onlyoffice-desktopeditors|' \
      ${onlyoffice}/share/applications/onlyoffice-desktopeditors.desktop > $out
    grep -q '^Exec=env QT_IM_MODULE=ibus ' $out
  '';

  blank = type: "${onlyoffice.derivation}/share/desktopeditors/converter/empty/en-GB/new.${type}";
in
{
  xdg.dataFile."applications/onlyoffice-desktopeditors.desktop".source = onlyofficeDesktop;

  # "New document" in Dux Files offers what lies in ~/Templates: ONLYOFFICE's own blank
  # files, on A4. Copies, because a document made from a read-only file is read-only itself.
  workstation.seed = {
    "Templates/Word document.docx".source = blank "docx";
    "Templates/Excel workbook.xlsx".source = blank "xlsx";
    "Templates/PowerPoint presentation.pptx".source = blank "pptx";

    # Zoom rewrites ~/.config/zoomus.conf, so it is seeded, not linked. enableWaylandShare
    # makes Zoom use the screencast portal (PipeWire) under niri; Zoom itself stays on
    # XWayland, its most stable backend. In Zoom choose Settings → Share Screen → Advanced →
    # "Screen capture mode on Wayland" = PipeWire Mode.
    ".config/zoomus.conf".source = pkgs.writeText "zoomus.conf" ''
      [General]
      enableWaylandShare=true
      xwayland=true
    '';
  };
}
