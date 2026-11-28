"""Build the addon and companion from their checked-in source."""
from pathlib import Path
import hashlib
import json
import os
import re
import shutil
import subprocess
import zipfile

def run(*args, **kwargs):
    subprocess.run(args, check=True, **kwargs)

request = json.loads(Path("release-request.json").read_text())
addon = request["maps"]
companion = request["companion"]
semver = r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)"
if not re.fullmatch(semver + r"(?:-(?:alpha|beta|rc)\.(?:0|[1-9][0-9]*))?", addon):
    raise SystemExit("Invalid addon release version")
if not re.fullmatch(semver, companion):
    raise SystemExit("Invalid companion release version")
toc = Path("SepulcherMaps/SepulcherMaps.toc").read_text()
if re.search(r"^## Version:\s*(\S+)\s*$", toc, re.M).group(1) != addon:
    raise SystemExit("Addon TOC version must equal release-request.json maps")
source = Path("selfupdate.go").read_text()
if re.search(r'^const companionVersion = "([^"]+)"', source, re.M).group(1) != companion:
    raise SystemExit("Companion source version must equal release-request.json companion")
# The owner-approved illustration is required for this version. Validate the
# exact prepared asset rather than publishing a broken or substituted image.
if addon != "0.1.0-alpha.5":
    art = Path("SepulcherMaps/KroldokIllustrated.blp")
    if not art.is_file():
        raise SystemExit("KroldokIllustrated.blp must be present before publishing")
    if hashlib.sha256(art.read_bytes()).hexdigest() != "b4e0da1fcbb60643c01b530b9cfc851d5c6b64d29ef413ba1e9cfec13a63cd08":
        raise SystemExit("Krol'dok illustration SHA-256 mismatch")
out = Path("dist")
out.mkdir(exist_ok=True)
package = out / f"SepulcherMaps-v{addon}.zip"
files = sorted(p for p in Path("SepulcherMaps").rglob("*") if p.is_file())
if not files:
    raise SystemExit("No addon files")
for p in files:
    if p.is_symlink() or p.suffix.lower() not in {".lua", ".xml", ".toc", ".blp", ".tga", ".ttf", ".otf", ".txt", ".md"}:
        raise SystemExit(f"Unexpected addon file: {p}")
    if p.suffix.lower() == ".lua":
        run("luac5.1", "-p", str(p))
with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED) as z:
    for p in files:
        entry = zipfile.ZipInfo(p.as_posix(), (2020, 1, 1, 0, 0, 0))
        entry.compress_type = zipfile.ZIP_DEFLATED
        entry.external_attr = 0o100644 << 16
        z.writestr(entry, p.read_bytes())
# Preserve the embedded bootstrap of the existing companion release when only
# Maps changes. For a new companion build, explicitly bump bootstrapVersion
# in main.go to the desired Maps version.
embedded = re.search(r'^const bootstrapVersion = "([^"]+)"', Path("main.go").read_text(), re.M).group(1)
if embedded == addon:
    shutil.copyfile(package, "bootstrap.zip")
else:
    if not re.fullmatch(semver + r"(?:-(?:alpha|beta|rc)\.(?:0|[1-9][0-9]*))?", embedded):
        raise SystemExit("Invalid embedded addon version")
    run("git", "archive", "--format=zip", "--output=bootstrap.zip", "refs/tags/v"+embedded, "SepulcherMaps")
run("lua5.1", "tests/zone-levels.lua")
run("lua5.1", "tests/instance-floors.lua")
run("lua5.1", "tests/floor-markers.lua")
run("lua5.1", "tests/dungeon-player-map.lua")
run("lua5.1", "tests/map-aspect.lua")
run("lua5.1", "tests/waypoints.lua")
run("lua5.1", "tests/walk-route.lua")
run("lua5.1", "tests/ground-nav.lua")
run("lua5.1", "tests/travel-pins.lua")
run("lua5.1", "tests/alpha15.lua")
run("lua5.1", "tests/window-resize.lua")
run("python3", "-m", "py_compile", "gui.py", "scripts/publish-release.py")
run("python3", "tests/monitor.py")
run("go", "test", "./...")
run("go", "vet", "./...")
binary = out / f"Sepulchers-Circle-Update-Companion-v{companion}-Linux-x64"
run("go", "build", "-trimpath", "-buildvcs=false", "-ldflags=-s -w", "-o", str(binary), ".", env={**os.environ, "CGO_ENABLED":"0", "GOOS":"linux", "GOARCH":"amd64"})
if binary.read_bytes()[:4] != b"\x7fELF":
    raise SystemExit("Companion build is not an ELF executable")
for path in (package, binary):
    print(f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path}")
