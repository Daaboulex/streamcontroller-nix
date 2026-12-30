# Development

```bash
git clone https://github.com/Daaboulex/streamcontroller-nix
cd streamcontroller-nix
nix develop
nix fmt
nix flake check --no-build
nix build .#streamcontroller
./result/bin/streamcontroller --help
nix build .#streamcontroller-cli
```

`nix develop` enters the dev shell and installs the pre-commit hooks. `nix fmt`
formats the flake and the two modules. `nix flake check --no-build` is the
evaluation check. The two builds produce the desktop application and the
offline command-line tool, and `./result/bin/streamcontroller --help` verifies
the binary.

## Checks

The flake imports the base module of
[nix-packaging-standard](https://github.com/Daaboulex/nix-packaging-standard),
which brings the hooks, the formatter and the dev shell.
[flake.nix](../flake.nix) adds checks of its own:

- `gui-starts-bare` starts the app where nothing of a desktop exists and fails
  when no window of it appears or it stops, and when it looks for a command or
  a library that is nowhere, unless `absent` names it with a reason.
- `vm-decks` boots a machine with the module, plugs in four virtual decks one
  after the other and fails when the user cannot open one or the app's library
  does not find it.
- `declared-pages-reach-the-deck` starts the app with two of its own virtual
  decks on the pages the Home Manager module wrote, and asks the running app
  what each deck shows. What it declares is
  [tests/declared.nix](../tests/declared.nix), which uses every option.
- `exported-pages-come-back` exports the files in
  [tests/app-data](../tests/app-data), declares the result and compares what
  the module writes with the files. After a change to the export script, write
  `tests/exported.golden` again:
  `bash export-config.sh --data-dir tests/app-data > tests/exported.golden`.
- `requirements-covered` reads upstream's `requirements.txt` against the
  Python environment the package is built with. The names it may skip are the
  `pythonRequirements.ignore` list in
  [.github/update.json](../.github/update.json).
- `module-eval-nixos` and `module-eval-hm` evaluate the two modules with every
  option set.

The package build runs upstream's tests, and the build of the command-line tool
runs [its own](../cli/cli_anything/streamcontroller/tests).

A real deck is the one thing no check has: that the app opens it, and that a
key press arrives, is seen only on a machine with a deck.

CI is [.github/workflows/ci.yml](../.github/workflows/ci.yml), which calls the
standard's package workflow.

## Upstream

| | |
|---|---|
| Project | [StreamController/StreamController](https://github.com/StreamController/StreamController) |
| License | GPL-3.0 |
| Tracked | Git tags |

Upstream sometimes flags a release as a prerelease on GitHub while shipping it
on Flathub as the current version, and the standard's release tracker skips
prereleases. Every upstream tag is a release, so the updater follows tags.

The pinned version and its hash are in [package.nix](../package.nix).
[.github/workflows/update.yml](../.github/workflows/update.yml) runs the
standard's update workflow on a schedule, configured by
[.github/update.json](../.github/update.json).
