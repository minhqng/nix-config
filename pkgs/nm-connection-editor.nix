{
  runCommand,
  networkmanagerapplet,
}:

# Only the connection editor from network-manager-applet: no nm-applet binary and, above
# all, no /etc/xdg/autostart/nm-applet.desktop, which would start a second NetworkManager
# secret agent next to Dux Shell's.
runCommand "nm-connection-editor-${networkmanagerapplet.version}"
  {
    meta = {
      inherit (networkmanagerapplet.meta) license platforms homepage;
      description = "NetworkManager connection editor without the nm-applet tray agent";
      mainProgram = "nm-connection-editor";
    };
  }
  ''
    mkdir -p $out/bin $out/share/applications $out/share/man/man1
    ln -s ${networkmanagerapplet}/bin/nm-connection-editor $out/bin/
    ln -s ${networkmanagerapplet}/share/applications/nm-connection-editor.desktop $out/share/applications/
    for dir in icons metainfo; do
      if [ -e ${networkmanagerapplet}/share/$dir ]; then
        ln -s ${networkmanagerapplet}/share/$dir $out/share/$dir
      fi
    done
    if [ -e ${networkmanagerapplet}/share/man/man1/nm-connection-editor.1.gz ]; then
      ln -s ${networkmanagerapplet}/share/man/man1/nm-connection-editor.1.gz $out/share/man/man1/
    fi
  ''
