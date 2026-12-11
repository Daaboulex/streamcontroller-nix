{
  lib,
  runCommand,
  weston,
  dbus,
  app,
}:
runCommand "gui-starts-bare"
  {
    nativeBuildInputs = [
      weston
      dbus
    ];
  }
  ''
    export HOME=$TMPDIR/home XDG_RUNTIME_DIR=$TMPDIR/runtime XDG_CONFIG_DIRS=$TMPDIR/no-config XDG_DATA_DIRS=
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_DIRS" "$TMPDIR/no-services"
    chmod 700 "$XDG_RUNTIME_DIR"
    cat > session.conf <<EOF
    <!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
    <busconfig>
      <type>session</type>
      <listen>unix:dir=$XDG_RUNTIME_DIR</listen>
      <auth>EXTERNAL</auth>
      <servicedir>$TMPDIR/no-services</servicedir>
      <policy context="default">
        <allow send_destination="*" eavesdrop="true"/>
        <allow eavesdrop="true"/>
        <allow own="*"/>
      </policy>
    </busconfig>
    EOF
    weston --backend=headless --socket=wayland-check --idle-time=0 > weston.log 2>&1 &
    for _ in $(seq 100); do
      [ -S "$XDG_RUNTIME_DIR/wayland-check" ] && break
      sleep 0.1
    done
    if [ ! -S "$XDG_RUNTIME_DIR/wayland-check" ]; then
      cat weston.log
      echo "FAIL: the headless compositor did not start"
      exit 1
    fi
    status=0
    WAYLAND_DISPLAY=wayland-check PYTHONFAULTHANDLER=1 \
      dbus-run-session --config-file=session.conf -- timeout 20 ${lib.getExe app} > app.log 2>&1 || status=$?
    if [ "$status" -ne 124 ]; then
      cat app.log
      echo "FAIL: ${app.name} exited with $status within 20 seconds in a session with no desktop data, no portals and GTK's default settings"
      exit 1
    fi
    if ! grep -q "Building main window" app.log; then
      cat app.log
      echo "FAIL: ${app.name} kept running but never built its main window"
      exit 1
    fi
    touch "$out"
  ''
