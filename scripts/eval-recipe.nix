# Evaluates a custom recipe for one version record without building it.
{
  # Path to a JSON file written by check_registry.py.
  request,
  # Nixpkgs source tree; fetched at the record's revision when null.
  nixpkgs ? null,
}:
let
  r = builtins.fromJSON (builtins.readFile request);
  source =
    if nixpkgs != null then
      nixpkgs
    else
      builtins.fetchTarball "https://github.com/NixOS/nixpkgs/archive/${r.nixpkgs_rev}.tar.gz";
  pkgs = import source {
    system = r.nix_system;
    config = { };
    overlays = [ ];
  };
in
(import r.recipe {
  inherit pkgs;
  prev = pkgs.lib.attrByPath r.nix_attribute null pkgs;
  inherit (r) version;
  src = pkgs.fetchurl { inherit (r.source) url sha256; };
  patches = map (
    p:
    builtins.path {
      inherit (p) path sha256;
      recursive = false;
    }
  ) r.patches;
}).drvPath
