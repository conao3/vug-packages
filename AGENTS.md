# vug-packages

`vug-packages` is the public exception-overlay registry for [vug](https://github.com/conao3/rust-vug). Standard packages resolve directly from a pinned Nixpkgs revision and `cache.nixos.org`; this repository holds only public exception records (`fast-lane`, `missing`, `patch`, and `upstream-binary`) targeting `x86_64-linux`.

The registry is a frozen reference archive: it accepts no pull requests and receives no version or security updates.

## Directory layout

- `lib/`: shared Starlark constructors (`lib/records.star`) loaded via `//lib/*.star`.
- `recipes/`: custom Nix derivations (`recipes/<file>.nix`, regular files up to 1 MiB) accepting `{ pkgs, prev ? null, version, src, patches ? [ ] }:`.
- `packages/<shard>/<name>/`: sharded package records (`<shard>` is the first 2 characters of `<name>`, padded with `_` for 1-character names), containing `package.star`, `versions/<version>.star`, and optional `patches/<file>.patch` (up to 8 MiB per patch).
- `scripts/`: `check_registry.py` rejects duplicate sources within a package and evaluates custom recipes to a derivation path through `eval-recipe.nix`, without building them.
- `tests/`: `test_records.py` runs the `lib/records.star` constructors through `vug record check-tree`.
- `docs/`: registry specification and field documentation (`docs/records.md`).
- `.github/workflows/`: CI workflow (`ci.yml`) and lockfile (`actions.lock`, managed with `gh actions-lock`).

## Starlark purity rules

- `package.star` and `versions/<version>.star` are pure deterministic Starlark data files evaluated without I/O, network access, environment variables, clocks, randomness, shell scripts, or external commands.
- `load()` statements may target only `//lib/*.star` or `.star` files inside the same `packages/<shard>/<name>/` directory. Symlinks and cross-package loads are rejected.

## Approval boundaries

[ts-vug-gate](https://github.com/conao3/ts-vug-gate) applied these classes while the registry was in operation:

- `record_change`: adding a new patch-free `packages/<shard>/<name>/versions/<version>.star` under an existing approved package within its declared `upstream.sources` was auto-merged after [Checks 1-8](https://github.com/conao3/rust-vug/blob/master/docs/merge-checks.md) passed.
- `approval_change`: adding, modifying, or deleting `package.star`, modifying or deleting an existing `versions/<version>.star`, or adding or modifying `patches/*.patch` required owner approval in addition to Checks 1-8.
- `repository_change`: any change outside `packages/`, including `recipes/`, `lib/`, `scripts/`, `tests/`, `docs/`, and `.github/`, required owner approval.

## Commits and local verification

- Touch one package per commit for package updates, using subjects such as `feat: add <name> <version>`, `feat(<name>): ...`, or `fix(<name>): ...`.
- Run every check before committing. Keep the `rust-vug` revision aligned with `env.VUG` in `.github/workflows/ci.yml`, which in turn matches the pin in the `ts-vug-gate` workflows. The Python checks need `vug` from that revision on `PATH` or its path in `VUG_BIN`:

```console
$ for f in recipes/*.nix; do nix-instantiate --parse "$f" > /dev/null; done
$ nix run github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -- record check-tree --root .
$ nix run github:NixOS/nixpkgs/643809054d65fdd466a63e3155b8c498cb483c04#nixfmt -- --check recipes/*.nix scripts/*.nix
$ nix shell github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -c python3 tests/test_records.py
$ nix shell github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -c python3 scripts/check_registry.py
```

- When updating GitHub Actions dependencies in `.github/workflows/`, refresh and verify `.github/workflows/actions.lock` with `gh actions-lock`.

## Public repository hygiene

- Write all code, comments, documentation, and commit messages in English.
- Never include private package records, private URLs, local filesystem paths, account IDs, company names, internal hostnames, machine details, or tokens in commits, pull requests, issues, or documentation. Reference only public URLs and GitHub Secret or Variable names when needed.
