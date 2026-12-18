{
  description = "Click to Component Chrome extension";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        inherit (pkgs) lib;

        manifest = lib.importJSON ./manifest.json;

        extension-src = lib.fileset.toSource {
          root = ./.;
          fileset = lib.fileset.unions [
            ./build.js
            ./content.css
            ./content.js
            ./icons/16.png
            ./icons/32.png
            ./icons/48.png
            ./icons/128.png
            ./injected.js
            ./manifest.json
            ./package-lock.json
            ./package.json
            ./popup.html
            ./popup.js
            ./src/background.js
          ];
        };

        extension-unpacked = pkgs.buildNpmPackage {
          pname = "click-to-component-chrome-extension";
          version = manifest.version;
          src = extension-src;
          npmDepsHash = "sha256-+I6wK7lYAHpZ5ECbrOgWuPrjkxuUSgsryuodJdqaVKQ=";

          installPhase = ''
            runHook preInstall
            mkdir -p $out/icons
            install -m644 manifest.json background.js content.js content.css injected.js popup.html popup.js $out/
            install -m644 icons/16.png icons/32.png icons/48.png icons/128.png $out/icons/
            runHook postInstall
          '';

          meta = {
            description = manifest.description;
            platforms = lib.platforms.all;
          };
        };

        extension = pkgs.runCommand "click-to-component-extension-${manifest.version}.zip" { } ''
          cd ${extension-unpacked}
          ${pkgs.zip}/bin/zip -r $out *
          ${pkgs.strip-nondeterminism}/bin/strip-nondeterminism --type zip $out
        '';
      in
      {
        packages = {
          default = extension-unpacked;
          inherit extension extension-unpacked;
        };

        formatter = pkgs.nixfmt;

        checks = {
          inherit extension extension-unpacked;
          nixfmt = pkgs.runCommand "click-to-component-nixfmt" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
            cd ${self}
            nixfmt --check flake.nix
            touch $out
          '';
        };

        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.nodejs
          ];
        };
      }
    );
}
