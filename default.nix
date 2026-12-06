{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.programs.licht-quickshell;
  musicPython = pkgs.python3.withPackages (p: [p.ytmusicapi]);
  qsMusicPy = pkgs.writeShellScriptBin "qs-music-py" ''
    exec ${musicPython}/bin/python3 "$@"
  '';
in {
  options.programs.licht-quickshell = {
    enable = lib.mkEnableOption "my Quickshell config";

    liveReload = lib.mkEnableOption ''
      editing the QML in place: ~/.config/quickshell links to a working copy
      of this repo's config folder and Quickshell reloads on every save, with
      no rebuild. Needs one rebuild to switch on or off, and requires
      liveReloadPath to be set
    '';

    variant = lib.mkOption {
      type = lib.types.enum ["legacy" "new"];
      default = "legacy";
      description = ''
        Which shell to install. "legacy" is the original `config` folder;
        "new" is the redesigned `shell` folder, migrated one surface at a
        time. With liveReload, liveReloadPath must point at the matching
        folder (`config` or `shell`).
      '';
    };

    liveReloadPath = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/home/alice/projects/quickshell-configs/config";
      description = ''
        Absolute path to a working copy of this repo's `config` folder.
        Only used (and required) when liveReload is enabled.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.liveReload || cfg.liveReloadPath != null;
        message = "programs.licht-quickshell.liveReload needs programs.licht-quickshell.liveReloadPath to be set.";
      }
    ];

    home.packages =
      (with pkgs; [
        quickshell
        imagemagick
        sound-theme-freedesktop
        grim
        qsMusicPy
        deno
      ])
      # The new design is set in Inter, and its package search builds its index with jq
      # (shell/nixsearch/index.sh); add them only when the new shell is used.
      ++ lib.optionals (cfg.variant == "new") [pkgs.inter pkgs.jq];

    xdg.configFile."quickshell" =
      if cfg.liveReload
      then {source = config.lib.file.mkOutOfStoreSymlink cfg.liveReloadPath;}
      else {
        source =
          if cfg.variant == "new"
          then ./shell
          else ./config;
        recursive = true;
      };

    # The normal setup makes ~/.config/quickshell a real folder of links;
    # going live needs it to be one link instead. Clear the old links first
    # (only links: anything else in there is left alone).
    home.activation.prepareQuickshellLiveReload = lib.mkIf cfg.liveReload (lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      d="$HOME/.config/quickshell"
      if [ -d "$d" ] && [ ! -L "$d" ]; then
        find "$d" -maxdepth 1 -type l -delete
        rmdir "$d" 2>/dev/null || true
      fi
    '');

    # After linkGeneration, not just writeBoundary: before it, the mkdir would
    # make ~/.config/quickshell a real folder and, with liveReload on,
    # home-manager could not replace it with its link.
    home.activation.linkWalColorsQml = lib.mkIf (cfg.variant == "legacy") (lib.hm.dag.entryAfter ["linkGeneration"] ''
      mkdir -p "$HOME/.cache/wal"
      # Seed with real QML, not an empty file: Quickshell fails to load an
      # empty WalColors.qml before the first `wal -i`.
      if [ ! -s "$HOME/.cache/wal/colors.qml" ]; then
        ${pkgs.coreutils}/bin/install -m 644 \
          ${./WalColors.fallback.qml} "$HOME/.cache/wal/colors.qml"
      fi
      ln -sfn "$HOME/.cache/wal/colors.qml" "$HOME/.config/quickshell/WalColors.qml"
    '');
  };
}
