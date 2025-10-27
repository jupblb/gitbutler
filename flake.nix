{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    unstablePkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    nix-playwright-browsers.url = "github:voidus/nix-playwright-browsers";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs = {
        nixpkgs.follows = "unstablePkgs";
      };
    };
  };
  outputs = { self, unstablePkgs, nixpkgs, flake-utils, rust-overlay, nix-playwright-browsers }:
    flake-utils.lib.eachDefaultSystem
      (system:
        let
          overlays = [ (import rust-overlay) ];
          unstable = import unstablePkgs {
            inherit system overlays;
          };
          pkgs = import nixpkgs {
            system = system;
            overlays = [ nix-playwright-browsers.overlays.${system}.default ];
          };

          rustToolchain = unstable.pkgsBuildHost.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;

          common = with pkgs; [
            gtk3
            glib
            glib-networking
            dbus
            openssl_3
            librsvg
            gettext
            libiconv
            libsoup_2_4
            libsoup_3
            nodejs_22
            corepack_22
            pkgs.playwright-browsers_v1_47_0
          ];

          # runtime Deps
          libraries = with pkgs; [
            cairo
            pango
            harfbuzz
            gdk-pixbuf
          ] ++ common;

          # compile-time deps
          packages = with pkgs; [
            curl
            wget
            pkg-config
            rustToolchain
          ] ++ common;
        in
        {
          devShells.default = pkgs.mkShell {
            nativeBuildInputs = packages;
            buildInputs = libraries;
            # shellHook = ''
            #   export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath libraries}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
            #   export XDG_DATA_DIRS="${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
            #   export GIO_MODULE_DIR="${pkgs.glib-networking.out}/lib/gio/modules/"
            #   export GIO_EXTRA_MODULES="${pkgs.glib-networking.out}/lib/gio/modules/"

            #   export PLAYWRIGHT_BROWSERS_PATH="${pkgs.playwright-browsers_v1_47_0}"
            #   export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
            #   export PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=true
            # '';
          };
        }
      );
}