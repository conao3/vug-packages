# Contributing

A pull request should change one package under `packages/<shard>/<name>/` (where `<shard>` is the first 2 characters of the name, padded with `_` for 1-character names).
Keep one package per commit and use commit subjects such as `feat: add <name> <version>`, `feat(<name>): ...`, or `fix(<name>): ...`.
The record schema is specified in [rust-vug/docs/record.md](https://github.com/conao3/rust-vug/blob/master/docs/record.md) and [docs/records.md](docs/records.md).

## Fast-lane version bump

For an existing approved package, add `packages/<shard>/<name>/versions/<version>.star` using `version(...)` from `//lib/records.star`:

```python
load("//lib/records.star", "version")

RECORD = version(
    version = "1.100.62",
    nixpkgs_rev = "643809054d65fdd466a63e3155b8c498cb483c04",
    url = "https://github.com/brave/brave-browser/releases/download/v1.100.62/brave-browser_1.100.62_amd64.deb",
    sha256 = "<64 lowercase hex>",
)
```

Compute the 64-character lowercase hex `sha256` digest directly from the upstream URL, or convert an existing SRI or nix32 hash:

```console
$ curl -fL <url> | sha256sum
$ nix hash convert --hash-algo sha256 --to base16 <sri-or-nix32-hash>
```

Check the tree locally before opening a pull request (keep the `rust-vug` revision aligned with `env.VUG` in `.github/workflows/ci.yml`):

```console
$ nix run github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -- record check-tree --root .
```

## Review policy

The merge gate evaluates `base` and `head` and classifies the change:

- `record_change`: adding a new patch-free `versions/<version>.star` for an already-approved package within its declared `upstream.sources`. Merged automatically once [Checks 1-8](https://github.com/conao3/rust-vug/blob/master/docs/merge-checks.md) pass.
- `approval_change`: adding or modifying `package.star`, modifying or deleting an existing `versions/<version>.star`, or adding or modifying patches. Requires [Checks 1-8](https://github.com/conao3/rust-vug/blob/master/docs/merge-checks.md) and owner approval on the latest head.
- `repository_change`: any file outside `packages/`, including `recipes/` and `lib/`. Requires owner approval.
