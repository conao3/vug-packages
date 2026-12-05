# vug-packages

The public exception-overlay registry for [vug](https://github.com/conao3/rust-vug).
Standard packages resolve directly from the Nixpkgs revision pinned in `vug.star` and `cache.nixos.org`.
This repository holds only public exception overlays (`fast-lane`, `missing`, `patch`, and `upstream-binary`).

```text
lib/
  records.star
recipes/
  brave.nix
packages/
  br/brave/
    package.star
    versions/
      1.100.59.star
```

Each package uses a two-layer model:

1. Owner-approved package metadata (`packages/<shard>/<name>/package.star`) and Nix recipe (`recipes/<name>.nix`, or built-in `nix-package` / `unpack-elf`).
2. Pure Starlark version data (`packages/<shard>/<name>/versions/<version>.star`), evaluated deterministically without I/O, network, environment variables, time, randomness, or processes.

Once a package's metadata and recipe are approved by the owner, a PR that only adds a new `versions/<version>.star` within the approved upstream origin is verified by 8 mechanical checks in `ts-vug-gate`, merged automatically, and published as a signed Nix binary cache output.

Check the tree with:

```console
$ nix run github:conao3/rust-vug -- record check-tree --root .
```

See [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/records.md](docs/records.md) for record details.
