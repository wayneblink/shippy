# Ship nightly, packaged for Nix

A flake for the [Ship language](https://ship-lang.dev/) nightly toolchain. It
bootstraps the compiler from the upstream source snapshot (`seed.ll.gz`) and
installs `ship`, `ship-serve`, `shipc`, `ship-tui`, `ship-studio`, and `ship-lsp`.

## Quick start

```sh
cd ~/fun/ship

nix build            # -> ./result/bin/ship
nix run .# -- --help # run without linking ./result
nix develop          # shell with ship + clang + pkg-config + sqlite
```

Create and run a project:

```sh
cd ~/fun
~/fun/ship/result/bin/ship new ship-faker
cd ship-faker
~/fun/ship/result/bin/ship test apps/ship-faker@live --mode both
~/fun/ship/result/bin/ship exec apps/ship-faker@live
~/fun/ship/result/bin/ship exec --hot apps/ship-faker@live
```

The packaged binaries are wrapped with the native toolchain on `PATH`
(`clang`, `ar`/`ld`, `pkg-config`, `sqlite`, `coreutils`), because Ship shells
out to `clang` both to link compiled programs and to build bundled C vendored
libraries such as SQLite. No system clang is required.

## About the pinned nightly

Shipping a nightly from a mutable URL is inherently racy: the archive at
`https://ship-lang.dev/downloads/ship-nightly.tar.gz` is replaced regularly and
its published checksum can change within minutes. The archive is therefore
vendored under `upstream/` and used as a local source path.

```text
upstream/ship-nightly.tar.gz          build 2fad8e338250db7a8ccf8ceec35837ad
upstream/ship-nightly.tar.gz.sha256   420b5ad6e9faa9bdd05b8d7d976f716c447b1a357ecc1259379d9afa3d3bff20
```

This is the last nightly verified to bootstrap, install, and run a project
here. The next nightly (`1b6e457c593fbc1afc8794e67c0048c5`) fails its own
bootstrap with:

```text
compiler/jvm-classfile.sexp:43: unsupported call Declarations.symbol_get on Declarations.Symbols
```

To try a newer nightly:

```sh
cd upstream
./update.sh                  # downloads + verifies the current archive
# then update the `release` string in ../flake.nix to the build id printed
cd ..
nix build
```

If the flake lives in a git repository, remember to `git add upstream/ship-nightly.tar.gz`
(the archive is a path inside the flake, so Nix only sees git-tracked files).

## Layout

```text
flake.nix                 package, app, and devShell definitions
flake.lock                pinned nixpkgs
upstream/ship-nightly.tar.gz
upstream/update.sh        refresh helper
```
