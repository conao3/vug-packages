#!/usr/bin/env python3
"""Run the constructors in lib/records.star through `vug record check-tree`."""

import hashlib
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

from check_registry import duplicate_sources, evaluated_records  # noqa: E402

VUG = os.environ.get("VUG_BIN", "vug")
PATCH = b"--- a/file\n+++ b/file\n"
PATCH_SHA256 = hashlib.sha256(PATCH).hexdigest()

PACKAGE = {
    "name": "demo",
    "license": "MIT",
    "reason": "missing",
    "recipe": "nix-package",
    "nix_attribute": ["demo"],
    "sources": ["https://example.com/demo/"],
}
VERSION = {
    "version": "1.0",
    "nixpkgs_rev": "0" * 40,
    "url": "https://example.com/demo/1.0.tar.gz",
    "sha256": "a" * 64,
}


def call(kind, variable, arguments):
    fields = "".join(f"    {key} = {value!r},\n" for key, value in arguments.items())
    return f'load("//lib/records.star", "{kind}")\n\n{variable} = {kind}(\n{fields})\n'


def evaluate(package=None, *versions):
    """Evaluate a tree with a `demo` package and its dependency `other`."""
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        shutil.copytree(ROOT / "lib", root / "lib")
        for metadata in ({**PACKAGE, **(package or {})}, {**PACKAGE, "name": "other"}):
            name = "other" if metadata["name"] == "other" else "demo"
            path = root / "packages" / name[:2] / name
            (path / "versions").mkdir(parents=True)
            (path / "package.star").write_text(call("package", "PACKAGE", metadata))
        demo = root / "packages/de/demo"
        (demo / "patches").mkdir()
        (demo / "patches/fix.patch").write_bytes(PATCH)
        for changes in versions or ({},):
            record = {**VERSION, **changes}
            path = demo / "versions" / f"{record['version']}.star"
            path.write_text(call("version", "RECORD", record))
        return evaluated_records(VUG, root)


class Records(unittest.TestCase):
    def version(self, **changes):
        return evaluate(None, changes)["packages/de/demo/versions/1.0.star"]

    def package(self, **changes):
        return evaluate(changes)["packages/de/demo/package.star"]

    def test_package_defaults(self):
        package = self.package()
        self.assertEqual(package["visibility"], "public")
        self.assertEqual(package["outputs"], ["out"])
        self.assertEqual(package["nix_system"], "x86_64-linux")
        self.assertIsNone(package["upstream"]["homepage"])

    def test_homepage(self):
        package = self.package(homepage="https://example.com/")
        self.assertEqual(package["upstream"]["homepage"], "https://example.com/")

    def test_optional_version_fields(self):
        patches = [{"file": "fix.patch", "sha256": PATCH_SHA256}]
        record = self.version(patches=patches, dependencies={"build": ["other"], "run": []})
        self.assertEqual(record["patches"], patches)
        self.assertEqual(record["dependencies"], {"build": ["other"], "run": []})

    def test_empty_optional_fields_equal_omitted_ones(self):
        omitted = self.version()
        self.assertEqual(self.version(patches=[], dependencies={}), omitted)
        self.assertEqual(self.version(dependencies={"build": [], "run": []}), omitted)

    def test_rejected_arguments(self):
        cases = [
            ("package", {"visibility": "public"}, "visibility"),
            ("package", {"license": ""}, "license must be a nonempty string"),
            ("package", {"nix_attribute": "demo"}, "nix_attribute must be a nonempty list"),
            ("package", {"sources": []}, "sources must be a nonempty list"),
            ("package", {"sources": ["git+ssh://git@example.com/demo"]}, "must be an HTTPS URL"),
            ("package", {"homepage": "http://example.com/"}, "homepage must be an HTTPS URL"),
            ("version", {"nixpkgs_rev": "0" * 39}, "nixpkgs_rev must be 40 lowercase hex digits"),
            ("version", {"sha256": "A" * 64}, "sha256 must be 64 lowercase hex digits"),
            ("version", {"sha256": "a" * 31 + "g" + "a" * 32}, "sha256 must be 64"),
            ("version", {"url": 1}, "url must be a nonempty string"),
            ("version", {"patches": "fix.patch"}, "patches must be a list"),
            ("version", {"patches": [{"file": "fix.patch"}]}, "patches item must be a dict"),
            ("version", {"dependencies": ["other"]}, "dependencies must be a dict"),
            ("version", {"dependencies": {"test": []}}, "dependencies key must be build or run"),
            ("version", {"dependencies": {"run": "other"}}, "dependencies run must be a list"),
        ]
        for kind, changes, message in cases:
            with self.subTest(kind=kind, changes=changes):
                with self.assertRaisesRegex(ValueError, message):
                    getattr(self, kind)(**changes)

    def test_duplicate_sources(self):
        other = {"version": "1.1", "url": "https://example.com/demo/1.1.tar.gz"}
        unique = evaluate(None, {}, {**other, "sha256": "b" * 64})
        self.assertEqual(duplicate_sources(unique), [])
        for changes, field in (
            (other, "sha256"),
            ({"version": "1.1", "sha256": "b" * 64}, "url"),
        ):
            with self.subTest(field=field):
                errors = duplicate_sources(evaluate(None, {}, changes))
                self.assertEqual(len(errors), 1)
                self.assertIn(f"source {field} is the same", errors[0])


if __name__ == "__main__":
    unittest.main()
