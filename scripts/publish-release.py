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
    releases = json.loads(gh("release", "list", "--limit", "100", "--json", "tagName,isDraft"))
    return next((r for r in releases if r["tagName"] == tag), None)

def publish(tag, asset, title, pre):
    if not asset.is_file():
        raise SystemExit(f"Missing artifact: {asset}")
    existing = find(tag)
    if existing:
        if existing["isDraft"]:
            raise SystemExit(f"Draft {tag} already exists. Inspect/delete it before retrying; no asset is overwritten.")
        info = json.loads(gh("release", "view", tag, "--json", "assets,isDraft"))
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
        details = json.loads(gh("api", f"repos/{{owner}}/{{repo}}/releases/tags/{tag}"))
        matches = [a for a in details["assets"] if a["name"] == asset.name]
        if matches and matches[0].get("digest") == digest and matches[0]["size"] == asset.stat().st_size:
            break
        time.sleep(5)
    else:
        raise SystemExit(f"GitHub digest missing or mismatched for {asset.name}; draft left unpublished.")
    gh("release", "edit", tag, "--draft=false", *flags)
    print(f"Published {tag}: {asset.name}")

maps = request["maps"]
companion = request["companion"]
publish("v"+maps, Path("dist") / f"SepulcherMaps-v{maps}.zip", "Sepulcher Maps "+maps, "-" in maps)
publish("companion-v"+companion, Path("dist") / f"Sepulchers-Circle-Update-Companion-v{companion}-Linux-x64", "Update Companion "+companion, False)
