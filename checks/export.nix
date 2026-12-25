{
  runCommand,
  writeText,
  jq,
  nixfmt,
  homeWith,
}:
let
  exported = (import ../tests/exported.golden).programs.streamcontroller;
  home = homeWith (exported // { dataPath = "/build/again"; });
  activation = writeText "activation" home.config.home.activation.streamcontrollerPages.data;
in
runCommand "exported-pages-come-back"
  {
    nativeBuildInputs = [
      jq
      nixfmt
    ];
    app = ../tests/app-data;
  }
  ''
    bash ${../export-config.sh} --data-dir "$app" > exported
    diff -u ${../tests/exported.golden} exported || {
      echo "::error::export-config.sh no longer prints tests/exported.golden for tests/app-data"
      exit 1
    }
    bash -eu ${activation}
    for file in pages/Default.json settings/pages.json; do
      diff -u <(jq -S . "$app/$file") <(jq -S . "again/$file") || {
        echo "::error::$file, exported and declared again, is not the file the app wrote"
        exit 1
      }
    done
    touch "$out"
  ''
