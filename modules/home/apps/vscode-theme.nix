{
  lib,
  vscode-utils,
  writeTextDir,
  symlinkJoin,
}:

# Mineral Jade for VS Code (dark and light), generated from modules/theme/mineral-jade.nix.
# Workbench: neutral surfaces with 1 px hairlines, jade for focus and primary actions only.
# Syntax: jade strings, blue functions, amethyst keywords, celadon types, champagne
# constants, muted italic comments; the integrated terminal uses the ANSI palette.
let
  palette = import ../../theme/mineral-jade.nix;

  alpha = colour: a: "${colour}${a}";

  ansiNames = [
    "Black"
    "Red"
    "Green"
    "Yellow"
    "Blue"
    "Magenta"
    "Cyan"
    "White"
  ];
  terminalColours =
    ansi:
    lib.listToAttrs (
      lib.imap0 (i: name: lib.nameValuePair "terminal.ansi${name}" (lib.elemAt ansi i)) ansiNames
      ++ lib.imap0 (
        i: name: lib.nameValuePair "terminal.ansiBright${name}" (lib.elemAt ansi (i + 8))
      ) ansiNames
    );

  theme =
    mode: c: ansi:
    let
      dark = mode == "dark";
      # Syntax colours: brighter ANSI variants on dark, the AA-checked light ones on light.
      s = {
        string = if dark then lib.elemAt ansi 10 else c.jade;
        function = c.info;
        keyword = c.amethyst;
        type = c.celadon;
        constant = c.champagne;
        parameter = lib.elemAt ansi (if dark then 7 else 0);
        punctuation = c.textSecondary;
        comment = c.textMuted;
        tag = c.info;
        attribute = c.champagne;
      };
    in
    {
      name = "Mineral Jade ${if dark then "Dark" else "Light"}";
      type = mode;
      semanticHighlighting = true;

      colors = {
        foreground = c.text;
        descriptionForeground = c.textSecondary;
        disabledForeground = c.textMuted;
        errorForeground = c.error;
        focusBorder = alpha c.jade "99";
        "widget.border" = c.outline;
        "widget.shadow" = alpha c.shadow "80";
        "selection.background" = alpha c.jade "55";
        "icon.foreground" = c.textSecondary;
        "sash.hoverBorder" = c.jade;
        "textLink.foreground" = c.info;
        "textLink.activeForeground" = c.jade;
        "textCodeBlock.background" = c.backgroundAlt;
        "textBlockQuote.background" = c.backgroundAlt;
        "textBlockQuote.border" = c.outline;
        "textPreformat.foreground" = c.champagne;

        "titleBar.activeBackground" = c.background;
        "titleBar.activeForeground" = c.text;
        "titleBar.inactiveBackground" = c.background;
        "titleBar.inactiveForeground" = c.textMuted;
        "titleBar.border" = c.outline;
        "menu.background" = c.elevated;
        "menu.foreground" = c.text;
        "menu.selectionBackground" = c.hover;
        "menu.separatorBackground" = c.outline;
        "menu.border" = c.outline;

        "activityBar.background" = c.backgroundAlt;
        "activityBar.foreground" = c.text;
        "activityBar.inactiveForeground" = c.textMuted;
        "activityBar.activeBorder" = c.jade;
        "activityBar.border" = c.outline;
        "activityBarBadge.background" = c.jade;
        "activityBarBadge.foreground" = c.onAccent;

        "sideBar.background" = c.backgroundAlt;
        "sideBar.foreground" = c.textSecondary;
        "sideBar.border" = c.outline;
        "sideBarTitle.foreground" = c.text;
        "sideBarSectionHeader.background" = c.backgroundAlt;
        "sideBarSectionHeader.foreground" = c.text;
        "sideBarSectionHeader.border" = c.outline;

        "list.activeSelectionBackground" = c.hover;
        "list.activeSelectionForeground" = c.text;
        "list.inactiveSelectionBackground" = alpha c.hover "99";
        "list.hoverBackground" = alpha c.hover "80";
        "list.focusOutline" = alpha c.jade "99";
        "list.highlightForeground" = c.jade;
        "list.errorForeground" = c.error;
        "list.warningForeground" = c.champagne;
        "tree.indentGuidesStroke" = c.outline;

        "editorGroupHeader.tabsBackground" = c.backgroundAlt;
        "editorGroupHeader.tabsBorder" = c.outline;
        "editorGroup.border" = c.outline;
        "tab.activeBackground" = c.background;
        "tab.activeForeground" = c.text;
        "tab.activeBorderTop" = c.jade;
        "tab.inactiveBackground" = c.backgroundAlt;
        "tab.inactiveForeground" = c.textMuted;
        "tab.hoverBackground" = c.background;
        "tab.border" = c.outline;
        "tab.unfocusedActiveBorderTop" = c.outline;
        "breadcrumb.foreground" = c.textMuted;
        "breadcrumb.focusForeground" = c.text;
        "breadcrumb.background" = c.background;

        "editor.background" = c.background;
        "editor.foreground" = c.text;
        "editorCursor.foreground" = c.jade;
        "editor.lineHighlightBackground" = c.backgroundAlt;
        "editor.lineHighlightBorder" = c.backgroundAlt;
        "editor.selectionBackground" = c.hover;
        "editor.inactiveSelectionBackground" = alpha c.hover "99";
        "editor.selectionHighlightBackground" = alpha c.jade "26";
        "editor.wordHighlightBackground" = alpha c.info "26";
        "editor.wordHighlightStrongBackground" = alpha c.amethyst "26";
        "editor.findMatchBackground" = alpha c.champagne "55";
        "editor.findMatchHighlightBackground" = alpha c.champagne "26";
        "editor.rangeHighlightBackground" = alpha c.jade "14";
        "editorLineNumber.foreground" = c.textMuted;
        "editorLineNumber.activeForeground" = c.text;
        "editorIndentGuide.background1" = c.outline;
        "editorIndentGuide.activeBackground1" = c.outlineStrong;
        "editorWhitespace.foreground" = c.outline;
        "editorRuler.foreground" = c.outline;
        "editorBracketMatch.background" = alpha c.jade "26";
        "editorBracketMatch.border" = alpha c.jade "80";
        "editorBracketHighlight.foreground1" = c.textSecondary;
        "editorBracketHighlight.foreground2" = c.info;
        "editorBracketHighlight.foreground3" = c.amethyst;
        "editorBracketHighlight.foreground4" = c.celadon;
        "editorBracketHighlight.foreground5" = c.champagne;
        "editorBracketHighlight.foreground6" = c.jade;
        "editorBracketHighlight.unexpectedBracket.foreground" = c.error;
        "editorError.foreground" = c.error;
        "editorWarning.foreground" = c.champagne;
        "editorInfo.foreground" = c.info;
        "editorHint.foreground" = c.textMuted;
        "editorGutter.addedBackground" = c.jade;
        "editorGutter.modifiedBackground" = c.info;
        "editorGutter.deletedBackground" = c.error;
        "editorOverviewRuler.border" = c.outline;
        "editorWidget.background" = c.elevated;
        "editorWidget.border" = c.outline;
        "editorSuggestWidget.background" = c.elevated;
        "editorSuggestWidget.selectedBackground" = c.hover;
        "editorSuggestWidget.highlightForeground" = c.jade;
        "editorHoverWidget.background" = c.elevated;
        "editorHoverWidget.border" = c.outline;
        "peekView.border" = c.jade;
        "peekViewEditor.background" = c.backgroundAlt;
        "peekViewResult.background" = c.elevated;
        "peekViewTitle.background" = c.elevated;
        "diffEditor.insertedTextBackground" = alpha c.jade "22";
        "diffEditor.removedTextBackground" = alpha c.error "22";
        "minimap.background" = c.background;
        "minimapSlider.background" = alpha c.hover "66";
        "scrollbar.shadow" = alpha c.shadow "00";
        "scrollbarSlider.background" = alpha c.hover "80";
        "scrollbarSlider.hoverBackground" = c.hover;
        "scrollbarSlider.activeBackground" = c.outlineStrong;

        "input.background" = c.backgroundAlt;
        "input.foreground" = c.text;
        "input.border" = c.outline;
        "input.placeholderForeground" = c.textMuted;
        "inputOption.activeBorder" = c.jade;
        "inputOption.activeBackground" = alpha c.jade "26";
        "inputValidation.errorBorder" = c.error;
        "inputValidation.errorBackground" = c.errorContainer;
        "dropdown.background" = c.elevated;
        "dropdown.border" = c.outline;
        "checkbox.background" = c.backgroundAlt;
        "checkbox.border" = c.outline;
        "button.background" = c.jade;
        "button.foreground" = c.onAccent;
        "button.hoverBackground" = c.onJadeContainer;
        "button.secondaryBackground" = c.hover;
        "button.secondaryForeground" = c.text;
        "button.secondaryHoverBackground" = c.elevatedHigh;
        "badge.background" = c.hover;
        "badge.foreground" = c.text;
        "progressBar.background" = c.jade;
        "keybindingLabel.background" = c.elevated;
        "keybindingLabel.border" = c.outline;
        "keybindingLabel.bottomBorder" = c.outline;

        "quickInput.background" = c.elevated;
        "quickInputList.focusBackground" = c.hover;
        "quickInputTitle.background" = c.elevated;
        "pickerGroup.foreground" = c.jade;
        "pickerGroup.border" = c.outline;
        "notifications.background" = c.elevated;
        "notifications.border" = c.outline;
        "notificationCenterHeader.background" = c.elevated;
        "notificationsErrorIcon.foreground" = c.error;
        "notificationsWarningIcon.foreground" = c.champagne;
        "notificationsInfoIcon.foreground" = c.info;

        "panel.background" = c.background;
        "panel.border" = c.outline;
        "panelTitle.activeForeground" = c.text;
        "panelTitle.activeBorder" = c.jade;
        "panelTitle.inactiveForeground" = c.textMuted;
        "statusBar.background" = c.background;
        "statusBar.foreground" = c.textSecondary;
        "statusBar.border" = c.outline;
        "statusBar.noFolderBackground" = c.background;
        "statusBar.debuggingBackground" = c.champagneContainer;
        "statusBar.debuggingForeground" = c.onChampagneContainer;
        "statusBarItem.hoverBackground" = c.hover;
        "statusBarItem.remoteBackground" = c.jadeContainer;
        "statusBarItem.remoteForeground" = c.onJadeContainer;

        "terminal.background" = c.background;
        "terminal.foreground" = c.text;
        "terminalCursor.foreground" = c.jade;
        "terminal.selectionBackground" = c.hover;
        "terminal.border" = c.outline;

        "gitDecoration.addedResourceForeground" = c.jade;
        "gitDecoration.modifiedResourceForeground" = c.info;
        "gitDecoration.deletedResourceForeground" = c.error;
        "gitDecoration.untrackedResourceForeground" = c.celadon;
        "gitDecoration.ignoredResourceForeground" = c.textMuted;
        "gitDecoration.conflictingResourceForeground" = c.champagne;
      }
      // terminalColours ansi;

      tokenColors = [
        {
          scope = [
            "comment"
            "punctuation.definition.comment"
          ];
          settings = {
            foreground = s.comment;
            fontStyle = "italic";
          };
        }
        {
          scope = [
            "string"
            "string.quoted"
            "string.template"
            "markup.inline.raw"
          ];
          settings.foreground = s.string;
        }
        {
          scope = [
            "constant.character.escape"
            "string.regexp"
          ];
          settings.foreground = s.type;
        }
        {
          scope = [
            "constant.numeric"
            "constant.language"
            "constant.other"
            "support.constant"
            "variable.other.constant"
            "variable.other.enummember"
          ];
          settings.foreground = s.constant;
        }
        {
          scope = [
            "keyword"
            "storage"
            "storage.type"
            "storage.modifier"
            "keyword.control"
          ];
          settings.foreground = s.keyword;
        }
        {
          scope = [
            "keyword.operator"
            "punctuation"
            "meta.brace"
          ];
          settings.foreground = s.punctuation;
        }
        {
          scope = [
            "entity.name.function"
            "support.function"
            "meta.function-call"
            "variable.function"
          ];
          settings.foreground = s.function;
        }
        {
          scope = [
            "entity.name.type"
            "entity.name.class"
            "entity.name.namespace"
            "support.type"
            "support.class"
            "entity.other.inherited-class"
          ];
          settings.foreground = s.type;
        }
        {
          scope = [
            "variable"
            "variable.other"
            "meta.definition.variable"
          ];
          settings.foreground = c.text;
        }
        {
          scope = [
            "variable.parameter"
            "meta.parameter"
          ];
          settings.foreground = s.parameter;
        }
        {
          scope = [
            "variable.language"
            "variable.language.this"
            "variable.language.self"
          ];
          settings = {
            foreground = s.keyword;
            fontStyle = "italic";
          };
        }
        {
          scope = [
            "entity.name.tag"
            "meta.tag"
          ];
          settings.foreground = s.tag;
        }
        {
          scope = [
            "entity.other.attribute-name"
            "support.type.property-name"
            "meta.object-literal.key"
          ];
          settings.foreground = s.attribute;
        }
        {
          scope = [ "markup.heading" ];
          settings = {
            foreground = c.jade;
            fontStyle = "bold";
          };
        }
        {
          scope = [ "markup.bold" ];
          settings.fontStyle = "bold";
        }
        {
          scope = [ "markup.italic" ];
          settings.fontStyle = "italic";
        }
        {
          scope = [
            "markup.underline.link"
            "string.other.link"
          ];
          settings.foreground = c.info;
        }
        {
          scope = [ "markup.inserted" ];
          settings.foreground = c.jade;
        }
        {
          scope = [ "markup.deleted" ];
          settings.foreground = c.error;
        }
        {
          scope = [ "markup.changed" ];
          settings.foreground = c.info;
        }
        {
          scope = [ "invalid" ];
          settings.foreground = c.error;
        }
      ];

      semanticTokenColors = {
        inherit (s)
          parameter
          type
          function
          keyword
          ;
        property = c.text;
        "variable.readonly" = s.constant;
        enumMember = s.constant;
        namespace = s.type;
        class = s.type;
        interface = s.type;
        method = s.function;
        macro = s.keyword;
      };
    };

  publisher = "workstation";
  name = "mineral-jade";

  manifest = {
    inherit name publisher;
    displayName = "Mineral Jade";
    description = "Dark graphite, desaturated jade, porcelain, silver sage and champagne.";
    version = "1.0.0";
    engines.vscode = "^1.80.0";
    categories = [ "Themes" ];
    contributes.themes = [
      {
        label = "Mineral Jade Dark";
        uiTheme = "vs-dark";
        path = "./themes/dark.json";
      }
      {
        label = "Mineral Jade Light";
        uiTheme = "vs";
        path = "./themes/light.json";
      }
    ];
  };

  src = symlinkJoin {
    name = "mineral-jade-vscode-src";
    paths = [
      (writeTextDir "package.json" (builtins.toJSON manifest))
      (writeTextDir "themes/dark.json" (builtins.toJSON (theme "dark" palette.dark palette.ansi.dark)))
      (writeTextDir "themes/light.json" (
        builtins.toJSON (theme "light" palette.light palette.ansi.light)
      ))
    ];
  };
in
vscode-utils.buildVscodeExtension {
  pname = "${publisher}-${name}";
  inherit (manifest) version;
  inherit src;
  vscodeExtPublisher = publisher;
  vscodeExtName = name;
  vscodeExtUniqueId = "${publisher}.${name}";
  # A plain directory, not a .vsix.
  unpackPhase = ''
    runHook preUnpack
    cp -rL --no-preserve=mode "$src" source
    sourceRoot=source
    runHook postUnpack
  '';
  meta.description = "Mineral Jade colour theme for VS Code";
}
