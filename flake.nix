{
  description = "StreamController — Linux Stream Deck application with plugin ecosystem";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    std = {
      url = "github:Daaboulex/nix-packaging-standard/release";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
  };

  outputs =
    inputs@{
      flake-parts,
      self,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      imports = [
        inputs.std.flakeModules.base
        {
          perSystem.std.option-reference = {
            "NixOS module" = ./module.nix;
            "Home Manager module" = ./hm-module.nix;
          };
        }
      ];

      flake.overlays.default = final: _prev: {
        streamcontroller = final.callPackage ./package.nix { };
      };
      flake.nixosModules.default = import ./module.nix;
      flake.homeModules.default = import ./hm-module.nix;

      perSystem =
        {
          system,
          pkgs,
          self',
          ...
        }:
        let
          declared = import ./tests/declared.nix {
            dataPath = "/build/data";
            image = "${pkgs.nixos-icons}/share/icons/hicolor/32x32/apps/nix-snowflake.png";
          };
          homeWith =
            settings:
            inputs.home-manager.lib.homeManagerConfiguration {
              inherit pkgs;
              modules = [
                ./hm-module.nix
                {
                  home = {
                    username = "ci";
                    homeDirectory = "/home/ci";
                    stateVersion = "24.05";
                  };
                  programs.streamcontroller = settings // {
                    enable = true;
                    package = self'.packages.streamcontroller;
                  };
                }
              ];
            };
        in
        {
          packages.streamcontroller = pkgs.callPackage ./package.nix { };
          packages.streamcontroller-cli = pkgs.callPackage ./cli/package.nix { };
          packages.default = self'.packages.streamcontroller;

          checks.gui-starts-bare = inputs.std.lib.guiStartsBare {
            inherit pkgs;
            app = self'.packages.streamcontroller;
            absent =
              pkgs.lib.genAttrs [ "cc" "gcc" "ld" ] (
                _:
                "Python's find_library asks a compiler where a library is, and the package hands the app its libraries"
              )
              // pkgs.lib.genAttrs [ "wl-copy" "wl-paste" ] (
                _: "pyclip looks for them when it loads, and only the Flatpak permission dialog copies with it"
              )
              // {
                udevadm = "the first start asks it whether the system's udev is older than 252";
              };
          };

          std.vm.decks = {
            usb = true;
            emulate = true;
            nodes.machine = {
              imports = [ self.nixosModules.default ];
              programs.streamcontroller = {
                enable = true;
                package = self'.packages.streamcontroller;
              };
              environment.systemPackages = [ self'.packages.streamcontroller.passthru.python ];
              services.getty.autologinUser = "alice";
              users.users.alice.isNormalUser = true;
            };
            testScript = ''
              FOUND = (
                  "from StreamDeck.DeviceManager import DeviceManager;"
                  "decks = DeviceManager().enumerate();"
                  "print(*(deck.vendor_id() * 65536 + deck.product_id() for deck in decks))"
              )


              def decks_the_app_finds():
                  return machine.succeed(f"runuser -u alice -- python3 -c '{FOUND}'").split()


              machine.wait_until_succeeds("loginctl list-sessions | grep alice")
              for vendor, product in [("0fd9", "0063"), ("0fd9", "0084"), ("0fd9", "00c6"), ("5548", "6670")]:
                  with subtest(f"the user opens a deck of {vendor}:{product}, and the app's library finds it"):
                      deck = usb.plug(vendor, product)
                      assert usb.opens("alice", deck.hidraw), deck
                      found = decks_the_app_finds()
                      assert found == [str(int(vendor + product, 16))], found
                      usb.unplug(deck)

              with subtest("another device of the maker stays closed"):
                  assert not usb.opens("alice", usb.plug("0fd9", "ffff").hidraw)
            '';
          };

          checks.declared-pages-reach-the-deck = import ./checks/declared-pages.nix {
            inherit (inputs.std.lib) inBareSession;
            inherit pkgs;
            app = self'.packages.streamcontroller;
            home = homeWith declared;
          };

          checks.exported-pages-come-back = pkgs.callPackage ./checks/export.nix { inherit homeWith; };

          # An env+source python app has no wheel metadata, so a new upstream
          # requirement ships silently (dasbus, 1.5.0-beta.15) -- this gate
          # reads the source's requirements.txt against the built env.
          checks.requirements-covered = inputs.std.lib.requirementsCoveredCheck {
            inherit pkgs;
            env = self'.packages.streamcontroller.passthru.python;
            src = self'.packages.streamcontroller.passthru.src;
            # One source of truth with update.sh's auto-add skip list.
            ignore = (builtins.fromJSON (builtins.readFile ./.github/update.json)).pythonRequirements.ignore;
          };

          checks.module-eval-nixos = inputs.std.lib.nixosModuleCheck {
            inherit (inputs) nixpkgs;
            inherit system;
            overlays = [ self.overlays.default ];
            module = ./module.nix;
            config.programs.streamcontroller = {
              enable = true;
              autostart = true;
            };
          };

          checks.module-eval-hm = inputs.std.lib.homeModuleCheck {
            inherit (inputs) nixpkgs home-manager;
            inherit system;
            overlays = [ self.overlays.default ];
            module = ./hm-module.nix;
            config.programs.streamcontroller = declared // {
              enable = true;
            };
          };
        };
    };
}
