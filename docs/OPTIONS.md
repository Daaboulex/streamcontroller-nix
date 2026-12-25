# Options

Every option the modules of this flake declare. This file is generated from the module sources: change a description there, then run `nix run .#std-write-option-reference`.

## Home Manager module

Declared in [hm-module.nix](../hm-module.nix).

### `programs.streamcontroller.enable`

Whether to enable declared StreamController pages.

Type: `boolean`. Default: `false`.

### `programs.streamcontroller.package`

The StreamController of this flake. A plugin's broken Python environment is rebuilt with the Python it runs on.

Type: `package`. Default: `pkgs.streamcontroller`.

### `programs.streamcontroller.assets`

Images to copy to `<dataPath>/assets/`, by file name.

Type: `attribute set of absolute path`. Default: `{ }`.

Example:

```nix
{
  "my-icon.png" = ./icons/my-icon.png;
}
```

### `programs.streamcontroller.dataPath`

Where this module writes. The packaged app reads `$XDG_DATA_HOME/StreamController`, the default; set another directory only for an app that reads another one, such as the Flatpak.

Type: `string`. Default: `"${config.xdg.dataHome}/StreamController"`.

### `programs.streamcontroller.defaultPages`

The page each deck opens with, by the deck's serial number. A deck that is not named keeps the one chosen in the app.

Type: `attribute set of string matching the pattern [^/]+`. Default: `{ }`.

Example:

```nix
{
  CL12345678 = "Main";
}
```

### `programs.streamcontroller.extraCommands`

Commands to run five seconds after the graphical session starts.

Type: `list of string`. Default: `[ ]`.

### `programs.streamcontroller.pageFiles`

Pages in the app's own JSON, by page name, installed beside the ones in `pages`.

Type: `attribute set of absolute path`. Default: `{ }`.

### `programs.streamcontroller.pages`

Pages written in Nix, by page name. A field of a key or of a setting that has no option can be set beside the others, under the app's own name.

Type: `lazy attribute set of (submodule)`. Default: `{ }`.

### `programs.streamcontroller.pages.<name>.extraConfig`

The other controls of the page file, `dials` and `touchscreens` for example, as the app writes them.

Type: `attribute set of (JSON value)`. Default: `{ }`.

Example:

```nix
{
  dials = {
    "0" = {
      states = {
        "0" = {
          labels = {
            center = {
              text = "Volume";
            };
          };
        };
      };
    };
  };
}
```

### `programs.streamcontroller.pages.<name>.keys`

The keys, named `COLxROW` and counted from 0 at the top left.

Type: `lazy attribute set of (open submodule of attribute set of (JSON value))`. Default: `{ }`.

Example:

```nix
{
  "0x0" = {
    states = {
      "0" = {
        label = {
          center = {
            text = "Play";
          };
        };
        media = {
          path = "/path/to/play.png";
        };
      };
    };
  };
}
```

### `programs.streamcontroller.pages.<name>.keys.<name>.states`

The states of the key, by number: "0", "1" and so on.

Type: `lazy attribute set of (open submodule of attribute set of (JSON value))`.

Default:

```nix
{
  "0" = { };
}
```

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.actions`

The actions of the key, each an `id` and the `settings` its plugin takes.

Type: `list of (JSON value)`. Default: `[ ]`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.background`

The key's background colour: red, green, blue and alpha, each 0 to 255.

Type: `null or (list of 8 bit unsigned integer; between 0 and 255 (both inclusive))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.background-control-action`

Which action sets the background colour. Null keeps `background`.

Type: `null or signed integer`. Default: `0`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.image-control-action`

Which action, counted from 0, sets the image. Null keeps `media`.

Type: `null or signed integer`. Default: `0`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label`

The labels of the key.

Type: `submodule`. Default: `{ }`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom`

The bottom label.

Type: `open submodule of attribute set of (JSON value)`. Default: `{ }`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom.color`

Red, green, blue and alpha, each 0 to 255.

Type: `null or (list of 8 bit unsigned integer; between 0 and 255 (both inclusive))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom.font-family`

Font family.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom.font-weight`

Font weight.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom.outline_width`

Outline width in pixels.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom.size`

Font size.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.bottom.text`

Label text.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center`

The center label.

Type: `open submodule of attribute set of (JSON value)`. Default: `{ }`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center.color`

Red, green, blue and alpha, each 0 to 255.

Type: `null or (list of 8 bit unsigned integer; between 0 and 255 (both inclusive))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center.font-family`

Font family.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center.font-weight`

Font weight.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center.outline_width`

Outline width in pixels.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center.size`

Font size.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.center.text`

Label text.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top`

The top label.

Type: `open submodule of attribute set of (JSON value)`. Default: `{ }`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top.color`

Red, green, blue and alpha, each 0 to 255.

Type: `null or (list of 8 bit unsigned integer; between 0 and 255 (both inclusive))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top.font-family`

Font family.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top.font-weight`

Font weight.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top.outline_width`

Outline width in pixels.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top.size`

Font size.

Type: `null or signed integer`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label.top.text`

Label text.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.label-control-actions`

Which action sets the top, the center and the bottom label. Null keeps `label`.

Type: `list of (null or signed integer)`.

Default:

```nix
[
  0
  0
  0
]
```

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.media`

The image or video of the key.

Type: `open submodule of attribute set of (JSON value)`. Default: `{ }`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.media.path`

The image or video the key shows.

Type: `null or string`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.media.size`

How much of the key it fills, 1 being all of it.

Type: `null or signed integer or floating point number`. Default: `null`.

### `programs.streamcontroller.pages.<name>.keys.<name>.states.<name>.media.valign`

Its vertical place, from -1 to 1.

Type: `null or signed integer or floating point number`. Default: `null`.

### `programs.streamcontroller.pages.<name>.settings`

The settings of the page, in the app's own field names, `auto-change` among them.

Type: `open submodule of attribute set of (JSON value)`. Default: `{ }`.

Example:

```nix
{
  auto-change = {
    decks = [
      "CL12345678"
    ];
    enable = true;
    stay-on-page = false;
    title = ".*";
    wm-class = "firefox";
  };
  brightness = {
    value = 40;
  };
}
```

### `programs.streamcontroller.pages.<name>.settings.background`

The picture or video behind the keys of the page.

Type: `null or (open submodule of attribute set of (JSON value))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.settings.background.overwrite`

Whether it replaces the deck's own while the page shows. The app ignores the rest without it.

Type: `boolean`. Default: `true`.

### `programs.streamcontroller.pages.<name>.settings.brightness`

The brightness of the page.

Type: `null or (open submodule of attribute set of (JSON value))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.settings.brightness.overwrite`

Whether it replaces the deck's own while the page shows. The app ignores the rest without it.

Type: `boolean`. Default: `true`.

### `programs.streamcontroller.pages.<name>.settings.brightness.value`

Brightness from 0 to 100.

Type: `integer between 0 and 100 (both inclusive)`.

### `programs.streamcontroller.pages.<name>.settings.screensaver`

The screensaver of the page.

Type: `null or (open submodule of attribute set of (JSON value))`. Default: `null`.

### `programs.streamcontroller.pages.<name>.settings.screensaver.overwrite`

Whether it replaces the deck's own while the page shows. The app ignores the rest without it.

Type: `boolean`. Default: `true`.

## NixOS module

Declared in [module.nix](../module.nix).

### `programs.streamcontroller.enable`

Whether to enable StreamController — Elgato Stream Deck control application.

Type: `boolean`. Default: `false`.

### `programs.streamcontroller.package`

The StreamController package to use.

Type: `package`. Default: `pkgs.streamcontroller`.

### `programs.streamcontroller.autostart`

Whether to autostart StreamController at login.

Type: `boolean`. Default: `false`.
