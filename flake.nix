{
  description = "Ship nightly language toolchain packaged for Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Build identifier from https://ship-lang.dev/download/.
      # This is the last nightly verified to bootstrap successfully. Newer
      # upstream nightlies (1b6e457c...) fail their own stage0 check with
      # "unsupported call Declarations.symbol_get on Declarations.Symbols".
      release = "2fad8e338250db7a8ccf8ceec35837ad";
    in
    {
      packages = forAllSystems (
        pkgs:
        let
          inherit (pkgs) lib;

          # The Makefile runs the bootstrap driver under `env -i PATH="<dir of
          # clang>:/usr/bin:/bin"`, so the extra programs it shells out to
          # (mkdir, sha256sum, ...) must live next to clang.
          buildShim = ''
            mkdir -p shim
            link_tools() {
              for f in "$1"/*; do
                [ -e "$f" ] || continue
                ln -sf "$f" "shim/$(basename "$f")"
              done
            }
            link_tools ${lib.getBin pkgs.coreutils}/bin
            link_tools ${lib.getBin pkgs.findutils}/bin
            link_tools ${lib.getBin pkgs.diffutils}/bin
            link_tools ${lib.getBin pkgs.gnused}/bin
            link_tools ${lib.getBin pkgs.gnugrep}/bin
            link_tools ${lib.getBin pkgs.gzip}/bin
            link_tools ${lib.getBin pkgs.pkg-config}/bin
            link_tools ${lib.getBin pkgs.clang}/bin
          '';

          # Programs Ship shells out to while building/running projects:
          # clang (and its binutils companions: ar, ld, ...) plus mkdir,
          # pkg-config for foreign packages, and the packaging tools.
          runtimePath = lib.makeBinPath [
            pkgs.clang
            pkgs.coreutils
            pkgs.pkg-config
            pkgs.sqlite
            pkgs.gnumake
            pkgs.gzip
          ];

          sqlitePkgConfigPath = lib.makeSearchPath "lib/pkgconfig" [ pkgs.sqlite.dev ];

          ship = pkgs.stdenv.mkDerivation {
            pname = "ship";
            version = "nightly-${builtins.substring 0 8 release}";

            # Vendored because the nightly URL is mutable and usually differs
            # from the checksum published a few minutes earlier. Refresh with
            # upstream/update.sh; upstream/ship-nightly.tar.gz.sha256 records
            # the exact archive this source came from.
            src = ./upstream/ship-nightly.tar.gz;
            # The archive has no single top-level directory.
            sourceRoot = ".";

            nativeBuildInputs = with pkgs; [
              clang
              gnumake
              gzip
              pkg-config
              makeWrapper
              coreutils
              findutils
              diffutils
              gnused
              gnugrep
            ];
            buildInputs = with pkgs; [ sqlite ];

            dontConfigure = true;
            enableParallelBuilding = false;

            preBuild = ''
              export HOME="$TMPDIR/ship-home"
              mkdir -p "$HOME"
              ${buildShim}
              export CLANG="$(realpath shim)/clang"
            '';

            buildPhase = ''
              runHook preBuild
              make all \
                CLANG="$CLANG" \
                OUT="$PWD/.tmp/ship-bootstrap"
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              make install \
                SKIP_BUILD=1 \
                PREFIX="$out" \
                CLANG="$CLANG" \
                OUT="$PWD/.tmp/ship-bootstrap"
              runHook postInstall
            '';

            postInstall = ''
              for prog in ship ship-serve shipc ship-tui ship-studio ship-lsp; do
                wrapProgram "$out/bin/$prog" \
                  --prefix PATH : "${runtimePath}" \
                  --prefix PKG_CONFIG_PATH : "${sqlitePkgConfigPath}"
              done
            '';

            meta = with lib; {
              description = "Ship nightly compiler and tools (self-hosted from seed.ll.gz)";
              homepage = "https://ship-lang.dev/";
              mainProgram = "ship";
              platforms = [ "x86_64-linux" ];
            };
          };
        in
        {
          inherit ship;
          default = ship;
        }
      );

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = "${self.packages.${pkgs.stdenv.hostPlatform.system}.ship}/bin/ship";
          meta.description = "Run the Ship nightly compiler";
        };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            self.packages.${pkgs.stdenv.hostPlatform.system}.ship
            pkgs.clang
            pkgs.gnumake
            pkgs.gzip
            pkgs.pkg-config
            pkgs.sqlite
          ];

          shellHook = ''
            echo "ship nightly 2fad8e33 -- clang, pkg-config, sqlite on PATH"
          '';
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
