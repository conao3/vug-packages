# Contributing

A pull request should change one package under `packages/<shard>/<name>/` (where `<shard>` is the first two characters of the name).
The record schema is specified in [rust-vug/docs/record.md](https://github.com/conao3/rust-vug/blob/master/docs/record.md) and [docs/records.md](docs/records.md).

## Fast-lane version bump

For an existing approved package, add `packages/<shard>/<name>/versions/<version>.star` using `version(...)` from `//lib/records.star`:

```python
load("//lib/records.star", "version")

RECORD = version(
    version = "1.100.59",
    nixpkgs_rev = "643809054d65fdd466a63e3155b8c498cb483c04",
    url = "https://github.com/brave/brave-browser/releases/download/v1.100.59/brave-browser_1.100.59_amd64.deb",
    sha256 = "<64 lowercase hex>",
)
```

Check the tree locally before opening a pull request:

```console
$ nix run github:conao3/rust-vug -- record check-tree --root .
```

## Review policy

The merge gate evaluates `base` and `head` and classifies the change:

- `record_change`: adding a new patch-free `versions/<version>.star` for an already-approved package within its declared `upstream.sources`. Merged automatically once Checks 1–8 pass.
- `approval_change`: adding or modifying `package.star`, modifying or deleting an existing `versions/<version>.star`, or adding or modifying patches. Requires Checks 1–8 and owner approval on the latest head.
- `repository_change`: any file outside `packages/`, including `recipes/` and `lib/`. Requires owner approval.
