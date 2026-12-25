{
  runCommand,
  writeText,
  weston,
  dbus,
  glib,
  jq,
  app,
  home,
}:
let
  inherit (home.config.programs.streamcontroller) dataPath;
  busConfig = writeText "session.conf" ''
    <!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
    <busconfig>
      <type>session</type>
      <listen>unix:tmpdir=/tmp</listen>
      <auth>EXTERNAL</auth>
      <policy context="default">
        <allow send_destination="*" eavesdrop="true"/>
        <allow eavesdrop="true"/>
        <allow own="*"/>
      </policy>
    </busconfig>
  '';
  activation = writeText "activation" home.config.home.activation.streamcontrollerPages.data;
  probe = writeText "probe" ''
    ${app}/bin/streamcontroller --data ${dataPath} > app.log 2>&1 &
    started=$!
    failed=0
    call() {
      gdbus call --session --dest com.core447.StreamController --object-path "/com/core447/StreamController$1" --method "''${@:2}" 2>&1
    }
    app() { call "" "com.core447.StreamController.$1" "''${@:2}"; }
    page() {
      call /controllers/fake_deck_1 org.freedesktop.DBus.Properties.Get com.core447.StreamController.Controller ActivePageName
    }
    is() {
      for _ in $(seq "''${patience:-10}"); do
        got=$("''${@:3}")
        [ "$got" != "$2" ] || { echo "ok   $1"; return; }
        kill -0 "$started" || { echo "::error::the app stopped before $1"; exit 1; }
        sleep 0.5
      done
      echo "::error::$1: the app answers $got and $2 is declared"
      failed=1
    }
    patience=180 is "a deck opens on its declared page, at the page's brightness" "(35,)" app GetBrightness fake-deck-1
    [ "$failed" = 0 ] || exit 1
    is "the other deck opens on its own" "(60,)" app GetBrightness fake-deck-2
    is "the deck goes to sleep" "()" app Sleep fake-deck-1
    is "the page's screensaver is the one that shows" "(5,)" app GetBrightness fake-deck-1
    is "the deck wakes up" "()" app Wake fake-deck-1
    is "a label reaches its key" "('Toggle',)" app GetLabel Default 0,0 0 center text
    is "its size does too" "('14',)" app GetLabel Default 0,0 0 center font-size
    is "and a field this module has no option for" "('left',)" app GetLabel Default 0,0 0 center align
    is "a background colour reaches its key" "('0,0,255,255',)" app GetBackgroundColor Default 0,0 0
    is "an image reaches its key" "('${dataPath}/assets/icon.png',)" app GetIcon Default 0,0 0
    is "and its place on the key" "('-0.5',)" app GetIconLayout Default 0,0 0 valign
    is "a window is announced" "()" app NotifyForegroundWindow "notes.txt" "Editor"
    is "a window switches to the page declared for it" "(<'Editor'>,)" page
    is "and so is the next" "()" app NotifyForegroundWindow "mail" "Mailer"
    is "and leaving the window goes back" "(<'Default'>,)" page
    is "a page file is handed over as it is" "('Kept',)" app GetLabel Kept 0,0 0 center text
    exit "$failed"
  '';
in
runCommand "declared-pages-reach-the-deck"
  {
    nativeBuildInputs = [
      weston
      dbus
      glib
      jq
    ];
  }
  ''
    export HOME=$TMPDIR/home XDG_RUNTIME_DIR=$TMPDIR/runtime XDG_CONFIG_DIRS=$TMPDIR/no-config XDG_DATA_DIRS=
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR" ${dataPath}/settings
    chmod 700 "$XDG_RUNTIME_DIR"
    echo '{ "dev": { "n-fake-decks": 2 } }' > ${dataPath}/settings/settings.json
    echo '{ "default-pages": { "another-deck": "/kept.json" } }' > ${dataPath}/settings/pages.json
    bash -eu ${activation}
    weston --backend=headless --renderer=pixman --socket=wayland-check --idle-time=0 > weston.log 2>&1 &
    export WAYLAND_DISPLAY=wayland-check
    status=0
    dbus-run-session --config-file=${busConfig} -- bash ${probe} || status=$?
    if ! jq -e '."default-pages"."another-deck" == "/kept.json"' ${dataPath}/settings/pages.json > /dev/null; then
      echo "::error::the first page of a deck that is not declared was dropped"
      status=1
    fi
    if [ "$status" != 0 ]; then
      grep -v 'DEBUG' app.log | tail -40
      exit 1
    fi
    touch "$out"
  ''
