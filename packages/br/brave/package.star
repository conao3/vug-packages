load("//lib/records.star", "package")

PACKAGE = package(
    name = "brave",
    license = "MPL-2.0",
    reason = "fast-lane",
    recipe = "recipes/brave.nix",
    nix_attribute = ["brave"],
    homepage = "https://brave.com/",
    sources = [
        "https://github.com/brave/brave-browser/releases/download/",
    ],
)
