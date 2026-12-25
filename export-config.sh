#!/usr/bin/env bash
set -euo pipefail

usage="usage: export-config.sh [--data-dir PATH] [--module]
Prints the pages of a running StreamController as Nix for programs.streamcontroller.
  --data-dir PATH  the directory the app keeps its data in; without it the Flatpak's when it holds pages, else \$XDG_DATA_HOME/StreamController
  --module         print a module that can be imported as a file
Needs jq and nixfmt on PATH."

data=""
wrap=false
while [ $# -gt 0 ]; do
  case "$1" in
  --data-dir)
    data=${2:?--data-dir needs a path}
    shift 2
    ;;
  --module)
    wrap=true
    shift
    ;;
  -h | --help)
    echo "$usage"
    exit 0
    ;;
  *)
    echo "$usage" >&2
    exit 2
    ;;
  esac
done

if [ -z "$data" ]; then
  data="$HOME/.var/app/com.core447.StreamController/data"
  [ -d "$data/pages" ] || data="${XDG_DATA_HOME:-$HOME/.local/share}/StreamController"
fi
shopt -s nullglob
pages=("$data"/pages/*.json)
[ ${#pages[@]} -gt 0 ] || {
  echo "export-config: $data holds no page; name the app's data directory with --data-dir" >&2
  exit 1
}
chosen="$data/settings/pages.json"
[ -s "$chosen" ] || chosen=<(echo '{}')

jq -n -r --argjson wrap "$wrap" --slurpfile chosen "$chosen" '
  def nix:
    def name: if test("^[a-zA-Z_][a-zA-Z0-9_-]*$") and (IN("assert", "else", "if", "in", "inherit", "let", "or", "rec", "then", "with") | not) then . else nix end;
    if type == "object" then "{ \(to_entries | map("\(.key | name) = \(.value | nix);") | join(" ")) }"
    elif type == "array" then "[ \(map(if type == "number" and . < 0 then "(\(nix))" else nix end) | join(" ")) ]"
    elif type == "string" then
      if test("[\\x00-\\x08\\x0b\\x0c\\x0e-\\x1f\\x7f]") then error("a text holds a control character Nix cannot write: \(tojson)")
      else tojson | gsub("\\$\\{"; "\\${") end
    elif type == "number" and . == floor then floor | tostring
    else tostring end;
  def present: with_entries(select(.value != null and .value != {}));
  def text: del(."font-size") + { size: ."font-size" } | present;
  def state:
    del(.labels, .media, .background) + (
      { label: (.labels // {} | map_values(text) | present), media: (.media // {} | present), background: .background.color }
      | present
    );
  def page:
    { keys: (.keys // {} | map_values(if .states then .states |= map_values(state) else empty end)), settings, extraConfig: del(.keys, .settings) }
    | present;

  {
    enable: true,
    defaultPages: ($chosen[0]."default-pages" // {} | present | map_values(split("/") | last | rtrimstr(".json"))),
    pages: ([inputs | { key: (input_filename | split("/") | last | rtrimstr(".json")), value: page }] | from_entries)
  }
  | present
  | "programs.streamcontroller = \(nix);"
  | if $wrap then "{ ... }: { \(.) }" else "{ \(.) }" end
' "${pages[@]}" | nixfmt -
