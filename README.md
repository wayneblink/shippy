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

Create and run a project inside the flake:

```sh
cd ~/fun/ship
nix develop                      # ship + clang + pkg-config + sqlite on PATH

ship new ship-faker              # creates ~/fun/ship/ship-faker
cd ship-faker
ship test apps/ship-faker@live --mode both
ship exec apps/ship-faker@live   # prints: hello from ship-faker
ship exec --hot apps/ship-faker@live
```

`nix develop` also works from inside `ship-faker` (it finds the parent flake),
so `nix develop -c ship test apps/ship-faker@live --mode both` works too.

The packaged binaries are wrapped with the native toolchain on `PATH`
(`clang`, `ar`/`ld`, `pkg-config`, `sqlite`, `coreutils`), because Ship shells
out to `clang` both to link compiled programs and to build bundled C vendored
libraries such as SQLite. No system clang is required.

### Why this directory is a git repo

Nix only copies git-tracked files from a git-backed flake. While its daemon is
running, Ship keeps a live Unix socket at `ship-faker/.ship/serve.sock`, and
Nix refuses to copy sockets (`file '/serve.sock' has an unsupported type`).
`.gitignore` excludes `.ship/` and `result`, so live runtime state and build
artifacts stay out of the flake source and `nix build` works even while the
daemon is running. If you add files the flake itself needs, `git add` them.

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

The archive is tracked in git; after running `update.sh`, `git add upstream/`
so Nix sees the new archive and checksum.

## Layout

```text
flake.nix                 package, app, and devShell definitions
flake.lock                pinned nixpkgs
.gitignore                ignores result/ and .ship/
.envrc                    `use flake` for direnv
ship-faker/               Ship project created with `ship new`
upstream/ship-nightly.tar.gz
upstream/update.sh        refresh helper
```
