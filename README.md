# vug-packages

> [!NOTE]
> **Project status**: `vug-packages` is a frozen reference archive. It accepts no pull requests and receives no version or security updates; see [Three Walls I Hit Building vug, a Custom Environment Manager on Nix, in 16 Days](https://s.conao3.com/blog/2026/126d56) for the measured results behind this decision.

The public exception-overlay registry for [vug](https://github.com/conao3/rust-vug).
Standard packages resolve directly from the Nixpkgs revision pinned in `vug.star` and `cache.nixos.org`.
This repository holds only public exception overlays (`fast-lane`, `missing`, `patch`, and `upstream-binary`).

```text
lib/
  records.star
recipes/
  brave.nix
scripts/
  check_registry.py
  eval-recipe.nix
tests/
  test_records.py
packages/
  br/brave/
    package.star
    versions/
      1.100.59.star
      1.100.62.star
```

Each package uses a two-layer model:

1. Owner-approved package metadata (`packages/<shard>/<name>/package.star`) and Nix recipe (`recipes/<name>.nix`, or built-in `nix-package` / `unpack-elf`).
2. Pure Starlark version data (`packages/<shard>/<name>/versions/<version>.star`), evaluated deterministically without I/O, network, environment variables, time, randomness, or processes.

While the registry was in operation, a PR that only added a new `versions/<version>.star` within an owner-approved upstream origin was verified by 8 mechanical checks in [ts-vug-gate](https://github.com/conao3/ts-vug-gate), merged automatically, and published as a signed Nix binary cache output.

Check the tree and its recipes with:

```console
$ nix run github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -- record check-tree --root .
$ nix shell github:conao3/rust-vug/a012e0971ec3bd329e13f0c28df81ccd0372440e -c python3 scripts/check_registry.py
```

See [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/records.md](docs/records.md) for record details.

## License

The repository is licensed under [Apache-2.0](LICENSE). `recipes/brave.nix` is derived from Nixpkgs under the MIT License; see [NOTICE](NOTICE).
