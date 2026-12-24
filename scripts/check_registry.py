#!/usr/bin/env python3
"""Check what `vug record check-tree` leaves out.

Rejects versions of one package that share a source URL or SHA-256, and
evaluates every custom recipe to a derivation path without building it.
"""

import argparse
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


def evaluated_records(vug, root):
    """Return the normalized records of a registry tree, keyed by path."""
    command = [vug, "--output", "json", "record", "check-tree", "--root", str(root), "--evaluated"]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode != 0:
        raise ValueError(result.stdout + result.stderr)
    return json.loads(result.stdout)["Records"]


def versions(records):
    """Yield (package directory, version record path, version record)."""
    for path, record in sorted(records.items()):
        if Path(path).parent.name == "versions":
            yield Path(path).parent.parent, path, record


def duplicate_sources(records):
    errors = []
    seen = {}
    for package, path, record in versions(records):
        for field in ("url", "sha256"):
            first = seen.setdefault((package, field, record["source"][field]), path)
            if first != path:
                errors.append(f"{path}: source {field} is the same as in {first}")
    return errors


def recipe_requests(records, root):
    requests = {}
    for package, path, record in versions(records):
        metadata = records[str(package / "package.star")]
        if not metadata["recipe"].startswith("recipes/"):
            continue
        requests[path] = {
            "recipe": str(root / metadata["recipe"]),
            "nix_system": metadata["nix_system"],
            "nix_attribute": metadata["nix_attribute"],
            "version": record["version"],
            "nixpkgs_rev": record["nixpkgs_rev"],
            "source": record["source"],
            "patches": [
                {"path": str(root / package / "patches" / p["file"]), "sha256": p["sha256"]}
                for p in record["patches"]
            ],
        }
    return requests


def evaluate_recipe(request, nixpkgs):
    """Return (derivation path, None) or (None, error)."""
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory, "request.json")
        path.write_text(json.dumps(request))
        command = ["nix-instantiate", "--eval", "--json", "--argstr", "request", str(path)]
        if nixpkgs:
            command += ["--arg", "nixpkgs", str(nixpkgs)]
        command.append(str(Path(__file__).resolve().with_name("eval-recipe.nix")))
        result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode != 0:
        return None, result.stderr
    return json.loads(result.stdout), None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path("."))
    parser.add_argument("--vug", default=os.environ.get("VUG_BIN", "vug"))
    parser.add_argument(
        "--nixpkgs", type=Path, help="local Nixpkgs tree to use instead of fetching each revision"
    )
    args = parser.parse_args()
    root = args.root.resolve()
    nixpkgs = args.nixpkgs.resolve() if args.nixpkgs else None

    try:
        records = evaluated_records(args.vug, root)
    except ValueError as error:
        sys.exit(str(error))
    errors = duplicate_sources(records)
    requests = recipe_requests(records, root)
    with ThreadPoolExecutor(max_workers=2) as pool:
        results = pool.map(lambda request: evaluate_recipe(request, nixpkgs), requests.values())
        for path, (drv, error) in zip(requests, results):
            if error:
                errors.append(f"{path}: recipe evaluation failed\n{error}")
            else:
                print(f"{path}: {drv}")
    if errors:
        sys.exit("\n".join(errors))


if __name__ == "__main__":
    main()
