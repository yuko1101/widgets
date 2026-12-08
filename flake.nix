{
  description = "Compositor-agnostic Wayland widgets (status bar) built with Quickshell";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      # Only the QML config goes into the store (docs and Nix files would just change its hash)
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./shell.qml
          ./bar
          ./components
          ./config
          ./services
          ./notifications
          ./media
        ];
      };
    in
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        packages = {
          default = self.packages.${system}.widgets;

          # `widgets`: runs Quickshell with this config.
          # coreutils / bash / systemd (busctl) are used by Process commands inside the QML.
          widgets = pkgs.callPackage (
            {
              writeShellApplication,
              quickshell,
              coreutils,
              bash,
              systemd,
              cava,
            }:
            writeShellApplication {
              name = "widgets";
              runtimeInputs = [
                quickshell
                coreutils
                bash
                systemd
                cava
              ];
              text = ''
                exec quickshell -p ${src} "$@"
              '';
              meta = {
                description = "Compositor-agnostic Wayland status bar built with Quickshell";
                homepage = "https://github.com/yuko1101/widgets";
                license = lib.licenses.mit;
                platforms = lib.platforms.linux;
              };
            }
          ) { };
        };

        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.quickshell
            pkgs.jq
            pkgs.cava
          ];
        };
      }
    )
    // {
      homeManagerModules.default = import ./nix/hm-module.nix self;
    };
}
