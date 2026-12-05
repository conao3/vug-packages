# Exception records

Standard packages do not live in this repository; `vug.star` resolves them directly from a pinned Nixpkgs revision and `cache.nixos.org`.

This repository stores public exception overlays for four reasons:

- `fast-lane`: upstream releases needed ahead of Nixpkgs (for example, `brave`).
- `missing`: public packages absent from the pinned Nixpkgs revision.
- `patch`: nixpkgs derivations carrying reviewed patches.
- `upstream-binary`: upstream binary distributions packaged via a reviewed Nix recipe.

## Two-layer structure

- `packages/<shard>/<name>/package.star` declares `PACKAGE` with `visibility = "public"`, `reason`, `recipe` (`"nix-package"`, `"unpack-elf"`, or `"recipes/<file>.nix"`), `nix_system`, `nix_attribute`, `outputs`, and `upstream.sources`. Any edit to `package.star` or `recipes/<file>.nix` requires owner approval.
- `packages/<shard>/<name>/versions/<version>.star` declares `RECORD` with `version`, `nixpkgs_rev`, `source` (`url`, `sha256`), and optional `dependencies` and `patches`. Adding a new patch-free version under an approved package is classified as `record_change` and auto-merged after passing Checks 1–8.

Private exceptions never enter this repository; they belong in a separate access-controlled ledger and private cache.
