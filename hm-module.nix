{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.streamcontroller;
  dataDir = cfg.dataPath;
  json = (pkgs.formats.json { }).type;

  present = lib.filterAttrs (_: value: value != null && value != { });
  open =
    options:
    lib.types.submodule {
      freeformType = lib.types.attrsOf json;
      inherit options;
    };
  optional =
    type: description:
    lib.mkOption {
      type = lib.types.nullOr type;
      default = null;
      inherit description;
    };
  part =
    type: description:
    lib.mkOption {
      inherit type description;
      default = { };
    };
  replacing =
    options: description:
    optional (open (
      options
      // {
        overwrite = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether it replaces the deck's own while the page shows. The app ignores the rest without it.";
        };
      }
    )) description;

  colour = lib.types.listOf lib.types.ints.u8;
  controls = lib.types.nullOr lib.types.int;

  label = open {
    text = optional lib.types.str "Label text.";
    size = optional lib.types.int "Font size.";
    color = optional colour "Red, green, blue and alpha, each 0 to 255.";
    font-family = optional lib.types.str "Font family.";
    font-weight = optional lib.types.int "Font weight.";
    outline_width = optional lib.types.int "Outline width in pixels.";
  };

  state = open {
    label = lib.mkOption {
      type = lib.types.submodule {
        options = lib.genAttrs [ "top" "center" "bottom" ] (position: part label "The ${position} label.");
      };
      default = { };
      description = "The labels of the key.";
    };
    media = part (open {
      path = optional lib.types.str "The image or video the key shows.";
      size = optional lib.types.number "How much of the key it fills, 1 being all of it.";
      valign = optional lib.types.number "Its vertical place, from -1 to 1.";
    }) "The image or video of the key.";
    background = optional colour "The key's background colour: red, green, blue and alpha, each 0 to 255.";
    actions = lib.mkOption {
      type = lib.types.listOf json;
      default = [ ];
      description = "The actions of the key, each an `id` and the `settings` its plugin takes.";
    };
    image-control-action = lib.mkOption {
      type = controls;
      default = 0;
      description = "Which action, counted from 0, sets the image. Null keeps `media`.";
    };
    label-control-actions = lib.mkOption {
      type = lib.types.listOf controls;
      default = [
        0
        0
        0
      ];
      description = "Which action sets the top, the center and the bottom label. Null keeps `label`.";
    };
    background-control-action = lib.mkOption {
      type = controls;
      default = 0;
      description = "Which action sets the background colour. Null keeps `background`.";
    };
  };

  settings = open {
    brightness = replacing {
      value = lib.mkOption {
        type = lib.types.ints.between 0 100;
        description = "Brightness from 0 to 100.";
      };
    } "The brightness of the page.";
    screensaver = replacing { } "The screensaver of the page.";
    background = replacing { } "The picture or video behind the keys of the page.";
  };

  page = lib.types.submodule {
    options = {
      keys = lib.mkOption {
        type = lib.types.lazyAttrsOf (open {
          states = lib.mkOption {
            type = lib.types.lazyAttrsOf state;
            default."0" = { };
            description = "The states of the key, by number: \"0\", \"1\" and so on.";
          };
        });
        default = { };
        example = {
          "0x0".states."0" = {
            label.center.text = "Play";
            media.path = "/path/to/play.png";
          };
        };
        description = "The keys, named `COLxROW` and counted from 0 at the top left.";
      };
      settings =
        part settings "The settings of the page, in the app's own field names, `auto-change` among them."
        // {
          example = {
            brightness.value = 40;
            auto-change = {
              enable = true;
              wm-class = "firefox";
              title = ".*";
              stay-on-page = false;
              decks = [ "CL12345678" ];
            };
          };
        };
      extraConfig = lib.mkOption {
        type = lib.types.attrsOf json;
        default = { };
        example = {
          dials."0".states."0".labels.center.text = "Volume";
        };
        description = "The other controls of the page file, `dials` and `touchscreens` for example, as the app writes them.";
      };
    };
  };

  misplaced =
    page:
    lib.intersectLists [ "auto-change" "background" "brightness" "screensaver" ] (
      lib.attrNames page.extraConfig
    );

  labelJson = label: present (removeAttrs label [ "size" ] // { font-size = label.size; });

  stateJson =
    state:
    removeAttrs state [
      "label"
      "media"
      "background"
    ]
    // present {
      labels = present (lib.mapAttrs (_: labelJson) state.label);
      media = present state.media;
      background = lib.mapNullable (color: { inherit color; }) state.background;
    };

  pageJson =
    page:
    {
      keys = lib.mapAttrs (_: key: key // { states = lib.mapAttrs (_: stateJson) key.states; }) page.keys;
    }
    // present { settings = present page.settings; }
    // page.extraConfig;

  pageFiles =
    lib.mapAttrs (
      name: page: pkgs.writeText "streamcontroller-page-${name}.json" (builtins.toJSON (pageJson page))
    ) cfg.pages
    // cfg.pageFiles;

  defaultPagesJson = pkgs.writeText "streamcontroller-default-pages.json" (
    builtins.toJSON {
      default-pages = lib.mapAttrs (_: page: "${dataDir}/pages/${page}.json") cfg.defaultPages;
    }
  );
in
{
  options.programs.streamcontroller = {
    enable = lib.mkEnableOption "declared StreamController pages";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.streamcontroller;
      defaultText = lib.literalExpression "pkgs.streamcontroller";
      description = "The StreamController of this flake. A plugin's broken Python environment is rebuilt with the Python it runs on.";
    };

    dataPath = lib.mkOption {
      type = lib.types.str;
      default = "${config.xdg.dataHome}/StreamController";
      defaultText = lib.literalExpression ''"''${config.xdg.dataHome}/StreamController"'';
      description = "Where this module writes. The packaged app reads `$XDG_DATA_HOME/StreamController`, the default; set another directory only for an app that reads another one, such as the Flatpak.";
    };

    pages = lib.mkOption {
      type = lib.types.lazyAttrsOf page;
      default = { };
      description = "Pages written in Nix, by page name. A field of a key or of a setting that has no option can be set beside the others, under the app's own name.";
    };

    pageFiles = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = "Pages in the app's own JSON, by page name, installed beside the ones in `pages`.";
    };

    defaultPages = lib.mkOption {
      type = lib.types.attrsOf (lib.types.strMatching "[^/]+");
      default = { };
      example = {
        "CL12345678" = "Main";
      };
      description = "The page each deck opens with, by the deck's serial number. A deck that is not named keeps the one chosen in the app.";
    };

    assets = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      example = lib.literalExpression ''
        {
          "my-icon.png" = ./icons/my-icon.png;
        }
      '';
      description = "Images to copy to `<dataPath>/assets/`, by file name.";
    };

    extraCommands = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Commands to run five seconds after the graphical session starts.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.package ? python;
        message = "programs.streamcontroller.package is not the build of this flake: it does not say which Python it runs on, which a plugin's environment is rebuilt with. Add the flake's overlay, or name its package.";
      }
    ]
    ++ lib.mapAttrsToList (name: page: {
      assertion = misplaced page == [ ];
      message = "programs.streamcontroller.pages.${name}.extraConfig holds ${lib.concatStringsSep ", " (misplaced page)}, which the app reads only under the page's settings: move it to programs.streamcontroller.pages.${name}.settings, in the app's own field names.";
    }) cfg.pages;

    # why: a Python update removes the store path a plugin's .venv links to.
    home.activation.streamcontrollerFixVenvs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      _plugins="${dataDir}/plugins"
      if [ -d "$_plugins" ]; then
        for _interrupted in "$_plugins"/*/.venv.broken; do
          [ -d "$_interrupted" ] || continue
          rm -rf "''${_interrupted%.broken}"
          mv "$_interrupted" "''${_interrupted%.broken}"
        done
        for venv in "$_plugins"/*/.venv; do
          [ -d "$venv" ] || continue
          if [ ! -f "$venv/bin/python3" ]; then
            _plugin="$(basename "$(dirname "$venv")")"
            _req="$(dirname "$venv")/requirements.txt"
            if [ -f "$_req" ]; then
              echo "StreamController: recreating broken venv for $_plugin"
              mv "$venv" "$venv.broken"
              if ${cfg.package.python}/bin/python3 -m virtualenv --system-site-packages "$venv" && "$venv/bin/pip" install -r "$_req"; then
                rm -rf "$venv.broken"
              else
                rm -rf "$venv"
                mv "$venv.broken" "$venv"
                warnEcho "StreamController: could not recreate the venv for $_plugin; the old one is kept and the next activation tries again"
              fi
            else
              echo "StreamController: removing broken venv for $_plugin"
              rm -rf "$venv"
            fi
          fi
        done
      fi
    '';

    home.activation.streamcontrollerMigrate = lib.hm.dag.entryBefore [ "streamcontrollerPages" ] (
      let
        oldDir = "${config.home.homeDirectory}/.var/app/com.core447.StreamController/data";
        marker = "${dataDir}/.migrated-from-flatpak";
      in
      ''
        if [ -d "${oldDir}" ] && [ ! -f "${marker}" ] && [ "${oldDir}" != "${dataDir}" ]; then
          echo "StreamController: migrating data from Flatpak path to native path"
          mkdir -p "${dataDir}"

          for dir in plugins settings cache Store icons wallpapers sd_plus_bar_wallpapers logs; do
            if [ -d "${oldDir}/$dir" ] && [ ! -d "${dataDir}/$dir" ]; then
              cp -a "${oldDir}/$dir" "${dataDir}/$dir"
              echo "StreamController: migrated $dir/"
            fi
          done

          if [ -f "${oldDir}/.skip-onboarding" ] && [ ! -f "${dataDir}/.skip-onboarding" ]; then
            cp "${oldDir}/.skip-onboarding" "${dataDir}/.skip-onboarding"
          fi

          touch "${marker}"
          echo "StreamController: migration complete (old data preserved at ${oldDir})"
        fi
      ''
    );

    home.activation.streamcontrollerPages =
      lib.mkIf (cfg.pages != { } || cfg.pageFiles != { } || cfg.defaultPages != { } || cfg.assets != { })
        (
          lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            mkdir -p "${dataDir}/pages"
            mkdir -p "${dataDir}/settings"
            mkdir -p "${dataDir}/assets"

            ${lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: src: ''
                if ! cmp -s "${src}" "${dataDir}/assets/${name}" 2>/dev/null; then
                  install -m 644 "${src}" "${dataDir}/assets/${name}"
                  echo "StreamController: updated asset '${name}'"
                fi
              '') cfg.assets
            )}

            ${lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: pageFile: ''
                if ! cmp -s "${pageFile}" "${dataDir}/pages/${name}.json" 2>/dev/null; then
                  install -m 644 "${pageFile}" "${dataDir}/pages/${name}.json"
                  echo "StreamController: updated page '${name}'"
                fi
              '') pageFiles
            )}

            ${lib.optionalString (cfg.defaultPages != { }) ''
              _chosen="${dataDir}/settings/pages.json"
              [ -s "$_chosen" ] || echo '{}' > "$_chosen"
              _merged=$(${lib.getExe pkgs.jq} -s '.[0] * .[1]' "$_chosen" ${defaultPagesJson})
              if [ "$_merged" != "$(${lib.getExe pkgs.jq} . "$_chosen")" ]; then
                printf '%s\n' "$_merged" > "$_chosen"
                echo "StreamController: updated default pages"
              fi
            ''}
          ''
        );

    systemd.user.services.streamcontroller-apply = lib.mkIf (cfg.extraCommands != [ ]) {
      Unit = {
        Description = "Apply StreamController device configuration";
        After = [ "graphical-session.target" ];
      };
      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStartPre = "${pkgs.coreutils}/bin/sleep 5";
        ExecStart = pkgs.writeShellScript "streamcontroller-apply" ''
          set -euo pipefail
          ${lib.concatStringsSep "\n" cfg.extraCommands}
          echo "StreamController config applied"
        '';
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
