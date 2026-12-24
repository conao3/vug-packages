"""Record constructors for the vug-packages exception registry.

Changes to this file require owner approval.
"""

def _check_string(field, value):
    if type(value) != "string" or not value:
        fail("%s must be a nonempty string, got %r" % (field, value))

def _check_strings(field, value):
    if type(value) != "list" or not value:
        fail("%s must be a nonempty list, got %r" % (field, value))
    for item in value:
        _check_string("%s item" % field, item)

def _check_https(field, value):
    _check_string(field, value)
    if not value.startswith("https://"):
        fail("%s must be an HTTPS URL, got %r" % (field, value))

def _check_hex(field, value, length):
    _check_string(field, value)
    if len(value) != length or value.strip("0123456789abcdef"):
        fail("%s must be %d lowercase hex digits, got %r" % (field, length, value))

def _check_patches(patches):
    if type(patches) != "list":
        fail("patches must be a list, got %r" % (patches,))
    for patch in patches:
        if type(patch) != "dict" or sorted(patch.keys()) != ["file", "sha256"]:
            fail("patches item must be a dict with file and sha256, got %r" % (patch,))
        _check_string("patches file", patch["file"])
        _check_hex("patches sha256", patch["sha256"], 64)

def _check_dependencies(dependencies):
    if type(dependencies) != "dict":
        fail("dependencies must be a dict, got %r" % (dependencies,))
    for kind, names in dependencies.items():
        if kind not in ["build", "run"]:
            fail("dependencies key must be build or run, got %r" % (kind,))
        if type(names) != "list":
            fail("dependencies %s must be a list, got %r" % (kind, names))
        for name in names:
            _check_string("dependencies %s item" % kind, name)

def package(
        name,
        license,
        reason,
        recipe,
        nix_attribute,
        sources,
        outputs = ["out"],
        nix_system = "x86_64-linux",
        homepage = None):
    _check_string("name", name)
    _check_string("license", license)
    _check_string("reason", reason)
    _check_string("recipe", recipe)
    _check_string("nix_system", nix_system)
    _check_strings("nix_attribute", nix_attribute)
    _check_strings("outputs", outputs)
    _check_strings("sources", sources)
    for source in sources:
        _check_https("sources item", source)
    upstream = {"sources": sources}
    if homepage != None:
        _check_https("homepage", homepage)
        upstream["homepage"] = homepage
    return {
        "schema_version": 1,
        "name": name,
        "license": license,
        "visibility": "public",
        "reason": reason,
        "recipe": recipe,
        "nix_system": nix_system,
        "nix_attribute": nix_attribute,
        "outputs": outputs,
        "upstream": upstream,
    }

def version(version, nixpkgs_rev, url, sha256, patches = None, dependencies = None):
    _check_string("version", version)
    _check_hex("nixpkgs_rev", nixpkgs_rev, 40)
    _check_https("url", url)
    _check_hex("sha256", sha256, 64)
    record = {
        "schema_version": 1,
        "version": version,
        "nixpkgs_rev": nixpkgs_rev,
        "source": {
            "url": url,
            "sha256": sha256,
        },
    }
    if patches != None:
        _check_patches(patches)
        if patches:
            record["patches"] = patches
    if dependencies != None:
        _check_dependencies(dependencies)
        dependencies = {kind: names for kind, names in dependencies.items() if names}
        if dependencies:
            record["dependencies"] = dependencies
    return record
