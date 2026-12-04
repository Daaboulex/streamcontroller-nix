# StreamController — Elgato Stream Deck control application for Linux.
# Python GTK4/libadwaita application with plugin ecosystem and Pyro5 RPC.
{
  lib,
  stdenv,
  python3Packages,
  fetchFromGitHub,
  wrapGAppsHook4,
  gobject-introspection,
  gtk4,
  libadwaita,
  webkitgtk_6_0,
  glib,
  cairo,
  pango,
  gdk-pixbuf,
  librsvg,
  libusb1,
  hidapi,
  libevdev,
  libportal,
  pulseaudio,
  libpulseaudio,
  ffmpeg,
  kdotool,
}:
let
  version = "1.5.0-beta.15";

  src = fetchFromGitHub {
    owner = "StreamController";
    repo = "StreamController";
    rev = version;
    hash = "sha256-3VJyutpd5dlnYea4v/W+8jnA9C8JrgkVpQ1ZY7zIjcU=";
  };

  python = python3Packages.python.withPackages (
    ps: with ps; [
      pygobject3
      pycairo
      pillow
      pyro5
      evdev
      pyudev
      pyusb
      pulsectl
      loguru
      click
      dbus-python
      psutil
      requests
      numpy
      websocket-client
      pydantic
      setproctitle
      natsort
      rich
      rpyc
      serpent
      cairosvg
      tqdm
      pyyaml
      jinja2
      werkzeug
      matplotlib
      imageio
      pyperclip
      rapidfuzz
      # Open the deck through hidapi's hidraw backend, not libusb. The bundled
      # python-elgato-streamdeck fork (nixpkgs hardcodes libhidapi-libusb.so)
      # detaches usbhid and drives the deck over libusb -- on hidapi 0.15.0 that
      # backend cannot reopen the path hid_enumerate returns and wedges the
      # device when the enumeration is freed, and it bypasses the kernel
      # usbhid.quirks a host may need for the deck's HID probe. hidraw opens
      # /dev/hidrawN via the kernel HID stack (uaccess granted by systemd's
      # AV-production-controller hwdb), never detaching the driver.
      (streamcontroller-streamdeck.overridePythonAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/StreamDeck/Transport/LibUSBHIDAPI.py \
            --replace-fail libhidapi-libusb.so libhidapi-hidraw.so
        '';
      }))
      usb-monitor
      python-wayland-extra
      indexed-bzip2
      opencv4
      async-lru
      bcrypt
      blinker
      cairocffi
      fuzzywuzzy
      levenshtein
      nltk
      pyclip
      pyspellchecker
      regex
      textual
      typing-inspection
      urllib3
      get-video-properties
      imageio-ffmpeg
      speedtest-cli
      pip
      websockets
      pygame
      python-vlc
      pyjwt
      cryptography
      redis
      flask
      python-osc
      aiofiles
      spotipy
      dasbus
      annotated-types
      certifi
      cffi
      charset-normalizer
      contourpy
      cssselect2
      cycler
      defusedxml
      distlib
      filelock
      fonttools
      idna
      itsdangerous
      joblib
      kiwisolver
      linkify-it-py
      markdown-it-py
      markupsafe
      mdit-py-plugins
      mdurl
      packaging
      platformdirs
      plumbum
      pycparser
      pydantic-core
      pygments
      pyparsing
      python-dateutil
      six
      tinycss2
      typing-extensions
      uc-micro-py
      webencodings
      # std:requirements-auto-add -- update.sh inserts nixpkgs-resolvable NEW
      # upstream requirements above this marker; the requirements-covered
      # check gates real coverage (see the standard's README).
      (streamcontroller-plugin-tools.overridePythonAttrs (old: {
        postPatch = (old.postPatch or "") + ''
                    cat > streamcontroller_plugin_tools/installation_helpers.py <<'EOF'
          import os
          import sys
          from subprocess import run

          def create_venv(path: str = ".venv", path_to_requirements_txt: str = None) -> None:
              print(f"Executing virtualenv with {sys.executable} for {path}")
              res = run([sys.executable, "-m", "virtualenv", "--system-site-packages", str(path)])
              if res.returncode != 0:
                  print(f"Virtualenv creation failed for {path}")

              if path_to_requirements_txt is None:
                  return

              # Use full path to pip inside venv and avoid 'source'
              pip_path = os.path.join(path, "bin", "pip")
              cmd = f"{pip_path} install -r {path_to_requirements_txt}"
              print(f"Running pip install: {cmd}")
              run(cmd, shell=True)
          EOF
        '';
      }))
      virtualenv
    ]
  );
in
python3Packages.stdenv.mkDerivation {
  pname = "streamcontroller";
  inherit version src;

  # The env and source feed the requirements-covered flake check.
  passthru = { inherit python src; };

  nativeBuildInputs = [
    wrapGAppsHook4
    gobject-introspection
    python3Packages.wrapPython
  ];

  buildInputs = [
    gtk4
    libadwaita
    webkitgtk_6_0
    glib
    cairo
    pango
    gdk-pixbuf
    librsvg
    libusb1
    hidapi
    libevdev
    libportal
    pulseaudio
    libpulseaudio
    python
  ];

  postPatch = ''
        # Fix: upstream references DeviceManager.USB_VID_ELGATO which doesn't exist —
        # USB_VID_ELGATO is defined on USBVendorIDs, not DeviceManager.
        # Replace with the literal Elgato USB vendor ID.
        substituteInPlace main.py src/backend/DeckManagement/DeckManager.py \
          --replace-fail 'DeviceManager.USB_VID_ELGATO' '0x0fd9'

        # Bypass venv activation for backends — use Nix-wrapped Python directly.
        # Upstream does `. venv/bin/activate && python3 backend.py` which fails on
        # NixOS because venv pythons hardcode store paths that break on updates.
        # Instead, skip activation and inject venv site-packages via PYTHONPATH
        # so plugin pip dependencies are still found.
        for file in src/backend/PluginManager/PluginBase.py src/backend/PluginManager/ActionCore.py; do
          substituteInPlace $file \
            --replace-fail 'if venv_path is not None:' 'if False: # Nix: bypassed activate'
        done

        # Inject venv site-packages via PYTHONPATH instead of venv activation
        substituteInPlace src/backend/PluginManager/PluginBase.py \
          --replace-fail 'log.info(f"Launching backend: {command}")' \
    'if venv_path and os.path.isdir(venv_path or ""):
                import glob
                sp = glob.glob(os.path.join(venv_path, "lib", "python*", "site-packages"))
                if sp:
                    command = f"PYTHONPATH={sp[0]}:$PYTHONPATH " + command
            log.info(f"Launching backend: {command}")'

        # Disable the app's built-in autostart mechanism on native installs.
        # The autostart option of the NixOS module (module.nix) replaces it —
        # the app's mechanism copies desktop files to ~/.config/autostart/
        # which conflicts with declarative management.
        substituteInPlace autostart.py \
          --replace-fail 'setup_autostart_desktop_entry(True, True)' 'return  # Nix: autostart handled by the NixOS module'
  '';

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/streamcontroller
    cp -r . $out/share/streamcontroller/

    # Create wrapper script
    mkdir -p $out/bin
    cat > $out/bin/streamcontroller <<WRAPPER
    #!/bin/sh
    exec ${python}/bin/python3 $out/share/streamcontroller/main.py --data "\''${XDG_DATA_HOME:-\$HOME/.local/share}/StreamController" "\$@"
    WRAPPER
    chmod +x $out/bin/streamcontroller

    # Desktop entry
    mkdir -p $out/share/applications
    cat > $out/share/applications/com.core447.StreamController.desktop <<EOF
    [Desktop Entry]
    Name=StreamController
    Comment=Control your Elgato Stream Deck
    Exec=$out/bin/streamcontroller
    Icon=com.core447.StreamController
    Terminal=false
    Type=Application
    Categories=Utility;
    StartupWMClass=streamcontroller
    EOF

    # Icons - copy the entire hicolor directory from Assets
    mkdir -p "$out/share/icons/hicolor"
    cp -r Assets/icons/hicolor/* "$out/share/icons/hicolor/"

    # udev rules
    mkdir -p $out/lib/udev/rules.d
    cp udev.rules $out/lib/udev/rules.d/70-streamcontroller.rules

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          libusb1
          hidapi
          libevdev
          glib
          stdenv.cc.cc.lib
          libpulseaudio
        ]
      }"
      --prefix PATH : "${
        lib.makeBinPath [
          ffmpeg
          kdotool
          python
        ]
      }"
      --set GSK_RENDERER ngl
    )
  '';

  # No tests in upstream
  doCheck = false;

  meta = {
    homepage = "https://github.com/StreamController/StreamController";
    description = "Elgato Stream Deck control application for Linux with plugin ecosystem";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "streamcontroller";
  };
}
