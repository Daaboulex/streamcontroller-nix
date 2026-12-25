{ dataPath, image }:
{
  inherit dataPath;
  assets."icon.png" = image;
  defaultPages = {
    fake-deck-1 = "Default";
    fake-deck-2 = "Editor";
  };
  extraCommands = [ "true" ];
  pageFiles.Kept = ./kept-page.json;

  pages.Default = {
    settings = {
      brightness.value = 35;
      screensaver = {
        enable = true;
        brightness = 5;
      };
    };
    keys."0x0".states."0" = {
      label = {
        top.text = "One";
        center = {
          text = "Toggle";
          size = 14;
          color = [
            255
            0
            0
            255
          ];
          font-family = "Sans";
          font-weight = 700;
          outline_width = 2;
          alignment = "left";
        };
      };
      background = [
        0
        0
        255
        255
      ];
      media = {
        path = "${dataPath}/assets/icon.png";
        size = 0.7;
        valign = -0.5;
      };
      actions = [
        {
          id = "com_core447_OSPlugin::RunCommand";
          settings.command = "echo \"$HOME\"";
        }
      ];
      label-control-actions = [
        0
        null
        0
      ];
    };
  };

  pages.Editor = {
    settings = {
      brightness.value = 60;
      background.show = true;
      auto-change = {
        enable = true;
        wm-class = "editor";
        title = ".*";
        stay-on-page = false;
        decks = [ "fake-deck-1" ];
      };
    };
    keys."1x0".states."0".label.bottom.text = "Save";
    extraConfig.dials."0".states."0".labels.center.text = "Volume";
  };
}
