# Contributing

> [!IMPORTANT]
> `vug-packages` is a frozen reference archive and does not accept pull requests. The rules below document how contributions worked while the registry was in operation, and apply to forks that reuse its structure.

A pull request changed one package under `packages/<shard>/<name>/` (where `<shard>` is the first 2 characters of the name, padded with `_` for 1-character names).
Each commit covered one package, with a subject such as `feat: add <name> <version>`, `feat(<name>): ...`, or `fix(<name>): ...`.
The record schema is specified in [rust-vug/docs/record.md](https://github.com/conao3/rust-vug/blob/master/docs/record.md) and [docs/records.md](docs/records.md).

## Fast-lane version bump

A version bump for an approved package added `packages/<shard>/<name>/versions/<version>.star` using `version(...)` from `//lib/records.star`:

```python
load("//lib/records.star", "version")

RECORD = version(
    version = "1.100.62",
    nixpkgs_rev = "643809054d65fdd466a63e3155b8c498cb483c04",
    url = "https://github.com/brave/brave-browser/releases/download/v1.100.62/brave-browser_1.100.62_amd64.deb",
    sha256 = "<64 lowercase hex>",
)
```

The 64-character lowercase hex `sha256` digest came directly from the upstream URL, or from converting an existing SRI or nix32 hash:

```console
$ curl -fL <url> | sha256sum
$ nix hash convert --hash-algo sha256 --to base16 <sri-or-nix32-hash>
```

To check the tree locally (keep the `rust-vug` revision aligned with `env.VUG` in `.github/workflows/ci.yml`), run:

```console
$ nix run github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -- record check-tree --root .
```

The full set of local verification commands is in [AGENTS.md](AGENTS.md#commits-and-local-verification).

## Review policy

The merge gate evaluated `base` and `head` and classified the change:

- `record_change`: adding a new patch-free `versions/<version>.star` for an already-approved package within its declared `upstream.sources`. Merged automatically after [Checks 1-8](https://github.com/conao3/rust-vug/blob/master/docs/merge-checks.md) passed.
- `approval_change`: adding or modifying `package.star`, modifying or deleting an existing `versions/<version>.star`, or adding or modifying patches. Required [Checks 1-8](https://github.com/conao3/rust-vug/blob/master/docs/merge-checks.md) and owner approval on the latest head.
- `repository_change`: any file outside `packages/`, including `recipes/` and `lib/`. Required owner approval.
