"""Publish immutable versioned assets only after the build and tests pass."""
from pathlib import Path
import hashlib
import json
import subprocess
import time

request = json.loads(Path("release-request.json").read_text())
target = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()

def gh(*args):
    return subprocess.check_output(["gh", *args], text=True).strip()

def find(tag):
    pages = json.loads(gh("api", "repos/{owner}/{repo}/releases?per_page=100", "--paginate", "--slurp"))
    return next((r for page in pages for r in page if r["tag_name"] == tag), None)

def publish(tag, asset, title, pre):
    if not asset.is_file():
        raise SystemExit(f"Missing artifact: {asset}")
    existing = find(tag)
    if existing:
        if existing["draft"]:
            raise SystemExit(f"Draft {tag} already exists. Inspect/delete it before retrying; no asset is overwritten.")
        info = existing
        if not any(a["name"] == asset.name for a in info["assets"]):
            raise SystemExit(f"Published release {tag} is missing expected asset; refusing overwrite.")
        print(f"{tag} already published; leaving it untouched.")
        return
    flags = ["--prerelease"] if pre else []
    if tag.startswith("companion-") or pre:
        flags += ["--latest=false"]
    gh("release", "create", tag, str(asset), "--draft", "--target", target,
       "--title", title, "--notes", "Automated build from validated repository source.", *flags)
    digest = "sha256:" + hashlib.sha256(asset.read_bytes()).hexdigest()
    for _ in range(12):
        details = find(tag) or {}
        matches = [a for a in details.get("assets", []) if a["name"] == asset.name]
        if matches and matches[0].get("digest") == digest and matches[0]["size"] == asset.stat().st_size:
            break
        time.sleep(5)
    else:
        raise SystemExit(f"GitHub digest missing or mismatched for {asset.name}; draft left unpublished.")
    latest = "false" if tag.startswith("companion-") or pre else "true"
    published = json.loads(gh("api", "--method", "PATCH", f"repos/{{owner}}/{{repo}}/releases/{details['id']}", "-F", "draft=false", "-f", f"make_latest={latest}"))
    if published["draft"]:
        raise SystemExit(f"{tag} still draft")
    print(f"Published {tag}: {asset.name}")

maps = request["maps"]
companion = request["companion"]
publish("v"+maps, Path("dist") / f"SepulcherMaps-v{maps}.zip", "Sepulcher Maps "+maps, "-" in maps)
publish("companion-v"+companion, Path("dist") / f"Sepulchers-Circle-Update-Companion-v{companion}-Linux-x64", "Update Companion "+companion, False)
