"""Import the exact previously tested v0.4.0 source archive once."""
from pathlib import Path
import hashlib
import zipfile

root = Path("source-bootstrap.zip")
expected = "d119524f2e82545c437e487444075aa4a6e147d6c9d19a7a0ce61657843d01d6"
if hashlib.sha256(root.read_bytes()).hexdigest() != expected:
    raise SystemExit("Unexpected bootstrap archive SHA-256; refusing import.")
allowed = {
    "catalog.go", "catalog_test.go", "main.go", "main_test.go",
    "selfupdate.go", "selfupdate_test.go", "go.mod", "gui.py", "CATALOG.md",
    "SepulcherMaps/Zoom.lua", "SepulcherMaps/EditMode.lua",
    "SepulcherMaps/Core.lua", "SepulcherMaps/Settings.lua",
    "SepulcherMaps/SepulcherMaps.toc", "SepulcherMaps/Waypoints.lua",
    "SepulcherMaps/Navigation.lua", "SepulcherMaps/UpdateStatus.lua",
    "SepulcherMaps/Map.lua",
}
with zipfile.ZipFile(root) as archive:
    if not allowed.issubset(archive.namelist()):
        raise SystemExit("Bootstrap source archive incomplete")
    for name in sorted(allowed):
        target = Path(name)
        if target.exists():
            raise SystemExit(f"Refusing to replace existing source: {name}")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(archive.read(name))
print("Imported exact v0.4.0 sources; embedded addon ZIP will be rebuilt.")
