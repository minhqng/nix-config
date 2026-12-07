{
  inputs,
  pkgs,
  ...
}:

let
  luciolePkg = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  programs.luciole = {
    enable = true;
    package = luciolePkg;
    checkConfig = true;

    # Palette colors (~/.config/luciole/colors.toml) are rendered dynamically by Noctalia's built-in luciole template.
    settings = {
      schema_version = 1;
      browser = {
        color_scheme = "auto";
        view_mode = "list";
        density = "compact";
        date_format = "iso";
        time_format = "24h";
        background_opacity = 1.0;
        corner_radius_scale = 1.3;
        show_hidden = false;
        show_preview = true;
        preview_width = 320;
        show_sidebar = true;
        always_show_tab_bar = true;
        compact_menus = true;
        show_close_buttons = false;
        directories_first = true;
        sort_by = "name";
      };
    };
  };
}
