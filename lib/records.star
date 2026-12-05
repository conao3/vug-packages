"""Record constructors for the vug-packages exception registry.

Changes to this file require owner approval.
"""

def package(
        name,
        license,
        reason,
        recipe,
        nix_attribute,
        sources,
        outputs = ["out"],
        nix_system = "x86_64-linux",
        visibility = "public",
        homepage = None):
    upstream = {"sources": sources}
    if homepage != None:
        upstream["homepage"] = homepage
    return {
        "schema_version": 1,
        "name": name,
        "license": license,
        "visibility": visibility,
        "reason": reason,
        "recipe": recipe,
        "nix_system": nix_system,
        "nix_attribute": nix_attribute,
        "outputs": outputs,
        "upstream": upstream,
    }

def version(version, nixpkgs_rev, url, sha256, patches = None, dependencies = None):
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
        record["patches"] = patches
    if dependencies != None:
        record["dependencies"] = dependencies
    return record
