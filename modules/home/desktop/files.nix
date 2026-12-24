{ pkgs, ... }:

# Dux Files: pictures of files, and the way back to earlier versions of them.
{
  # Dux draws the thumbnails of JPEG files itself and forgets to turn the ones of a phone
  # held upright. It prefers a thumbnailer found in the user's own directory; Glycin turns
  # them, and is faster.
  xdg.dataFile."thumbnailers/glycin-image-rs.thumbnailer".source =
    "${pkgs.glycin-thumbnailer}/share/thumbnailers/glycin-image-rs.thumbnailer";

  # The hourly snapshots of /home (hosts/inspiron-7620/storage.nix), as "Previous Versions"
  # on Windows: open one, find the file, copy it back.
  xdg.desktopEntries.previous-versions = {
    name = "Previous Versions";
    genericName = "Hourly snapshots of your files";
    comment = "Find a file as it was some hours, days or weeks ago";
    icon = "document-open-recent";
    exec = "dfiles open /.snapshots";
    categories = [ "Utility" ];
    settings.Keywords = "backup;restore;undo;deleted;history;snapshot;";
  };
}
