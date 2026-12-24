# Exception records

> [!WARNING]
> This registry is a frozen reference archive and receives no security updates. Assume that every recorded version, including each `brave` release, contains publicly known vulnerabilities, and do not install it for everyday use. Existing version records remain only as examples of the format and are neither withdrawn nor marked as deprecated.

Standard packages do not live in this repository; `vug.star` resolves them directly from a pinned Nixpkgs revision and `cache.nixos.org`.

This repository holds public exception overlays for four reasons:

- `fast-lane`: upstream releases needed ahead of Nixpkgs (for example, `brave`).
- `missing`: public packages absent from the pinned Nixpkgs revision.
- `patch`: nixpkgs derivations carrying reviewed patches.
- `upstream-binary`: upstream binary distributions packaged via a reviewed Nix recipe.

Records target `x86_64-linux` only, with a single `source` archive per version record.

## Two-layer structure

- `packages/<shard>/<name>/package.star` declares `PACKAGE` via `package(...)` from `//lib/records.star`. While the registry was in operation, any edit to `package.star` or `recipes/<file>.nix` required owner approval.
- `packages/<shard>/<name>/versions/<version>.star` declares `RECORD` via `version(...)` from `//lib/records.star`. While the registry was in operation, adding a new patch-free version under an approved package was classified as `record_change` and auto-merged after passing [Checks 1-8](https://github.com/conao3/rust-vug/blob/master/docs/merge-checks.md).

Both constructors emit `schema_version = 1` automatically. `package(...)` always emits `visibility = "public"` and takes no argument for it, because private records never enter this repository.

The constructors call `fail()` on a value of the wrong type, an empty required value, a URL that does not start with `https://`, or a malformed `nixpkgs_rev` or `sha256`. `vug record check-tree` remains the authority for the full schema.

### `package(...)` fields (`package.star`)

| Argument | Emitted field | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `name` | `name` | Yes | - | Package name matching `packages/<shard>/<name>/` (`<shard>` is the first 2 characters, padded with `_` for 1-character names). |
| `license` | `license` | Yes | - | Nonempty license string (for example, `"MPL-2.0"`). |
| `reason` | `reason` | Yes | - | `"fast-lane"`, `"missing"`, `"patch"`, or `"upstream-binary"`. |
| `recipe` | `recipe` | Yes | - | `"nix-package"`, `"unpack-elf"`, or `"recipes/<file>.nix"`. |
| `nix_attribute` | `nix_attribute` | Yes | - | Nonempty Nixpkgs attribute path list (for example, `["brave"]`). |
| `sources` | `upstream.sources` | Yes | - | Nonempty list of allowed HTTPS source URL prefixes. |
| `outputs` | `outputs` | No | `["out"]` | Derivation output names (`"unpack-elf"` supports `["out"]` only). |
| `nix_system` | `nix_system` | No | `"x86_64-linux"` | Target Nix system (`"x86_64-linux"` only). |
| `homepage` | `upstream.homepage` | No | `None` | Optional HTTPS homepage URL; omitted from `upstream` when `None`. |

### `version(...)` fields (`versions/<version>.star`)

| Argument | Emitted field | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `version` | `version` | Yes | - | Version string matching the `<version>.star` filename stem. |
| `nixpkgs_rev` | `nixpkgs_rev` | Yes | - | Full 40-character lowercase hex Nixpkgs commit SHA. |
| `url` | `source.url` | Yes | - | HTTPS source URL matching a declared `upstream.sources` prefix at a path boundary. |
| `sha256` | `source.sha256` | Yes | - | 64-character lowercase hex SHA-256 digest of the source bytes. |
| `patches` | `patches` | No | `None` | Optional list of `{"file": "<name>.patch", "sha256": "<64 lowercase hex>"}` dicts; omitted when `None` or empty. |
| `dependencies` | `dependencies` | No | `None` | Optional `{"build": [...], "run": [...]}` dict naming other packages in this registry; empty lists are dropped, and the field is omitted when nothing remains. |

Sources are HTTPS only. The vug schema also allows `git+ssh` sources with a `rev`, but those need private credentials, so `version(...)` has no `rev` argument.

## Recipes and patches

- Custom Nix recipes live at `recipes/<file>.nix`, where `<file>.nix` is a regular file of at most 1 MiB matching `^[a-z0-9][a-z0-9+._-]*\.nix$` without `..`.
- Each custom recipe is called with `{ pkgs, prev ? null, version, src, patches ? [ ] }:`, where `prev` is the previous Nixpkgs attribute value (or `null` when absent).
- Patch files live at `packages/<shard>/<name>/patches/<name>.patch`. Each patch must be a regular nonexecutable file with a `.patch` extension, at most 8 MiB, whose SHA-256 matches its entry in `patches`.

Private exceptions never enter this repository; they belong in a separate access-controlled ledger and private cache.
