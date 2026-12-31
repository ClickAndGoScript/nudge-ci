"""Carries compiled third-party dependencies from run to run, and nothing else.

`pack` moves into $RUNNER_TEMP/depcache only what belongs to a package of the public crate
registry: an allow list, so the repository's own crates, its build script output, test programs
and final binaries are never included. `unpack` puts it back. Prints only counts; the names of
what was kept go to the encrypted log.
"""

import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

TEMP = Path(os.environ["RUNNER_TEMP"])
STORE = TEMP / "depcache"
TARGET = TEMP / "target"
CARGO = Path(os.environ.get("CARGO_HOME") or Path.home() / ".cargo")
# The parts of the registry that are copies of what crates.io publishes.
REGISTRY = ("registry/index", "registry/cache")


def move(source, destination):
    if source.exists():
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(source), str(destination))


def names():
    """Package and library names of registry packages, minus any the repository also uses."""
    out = subprocess.run(
        ["cargo", "metadata", "--format-version", "1", "--locked"],
        cwd=TEMP / "src", check=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    ).stdout
    packages, libraries, own = set(), set(), set()
    for package in json.loads(out)["packages"]:
        registry = (package.get("source") or "").startswith("registry+")
        targets = {t["name"].replace("-", "_") for t in package["targets"]}
        if registry:
            packages.add(package["name"])
            libraries |= targets
        else:
            own |= targets | {package["name"], package["name"].replace("-", "_")}
    return packages - own, libraries - own


def profiles():
    """target/<profile> and target/<triple>/<profile>."""
    for deps in [*TARGET.glob("*/deps"), *TARGET.glob("*/*/deps")]:
        yield deps.parent


def pack():
    packages, libraries = names()
    shutil.rmtree(STORE, ignore_errors=True)
    library = re.compile(r"^lib(.+)-[0-9a-f]{16}\.(rlib|rmeta|dylib)$")
    unit = re.compile(r"^(.+)-[0-9a-f]{16}$")
    kept = []
    for profile in profiles():
        relative = profile.relative_to(TARGET)
        for entry in (profile / "deps").iterdir():
            match = library.match(entry.name)
            if match and match[1] in libraries and entry.is_file():
                kept.append(relative / "deps" / entry.name)
        for folder in ("build", ".fingerprint"):
            for entry in (profile / folder).glob("*"):
                match = unit.match(entry.name)
                if match and match[1] in packages:
                    kept.append(relative / folder / entry.name)
    for path in kept:
        move(TARGET / path, STORE / "target" / path)
    for part in REGISTRY:
        move(CARGO / part, STORE / "cargo" / part)
    with open(TEMP / "report" / "build.log", "a", encoding="utf-8") as log:
        log.write("\n===== cached =====\n" + "".join(f"{p.as_posix()}\n" for p in sorted(kept)))
    print(f"{len(kept)} third-party entries kept")
    if not kept:
        sys.exit(1)


def unpack():
    count = 0
    for root, destination in ((STORE / "target", TARGET), (STORE / "cargo", CARGO)):
        if root.is_dir():
            shutil.copytree(root, destination, dirs_exist_ok=True)  # keeps modification times
            count += 1
    shutil.rmtree(STORE, ignore_errors=True)
    print("dependencies restored" if count else "no cached dependencies")


{"pack": pack, "unpack": unpack}[sys.argv[1]]()
