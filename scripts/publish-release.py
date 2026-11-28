"""Publish immutable versioned assets only after the build and tests pass."""
from pathlib import Path
import hashlib
import base64
import os
import re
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


# Publish a compact raw-file index only AFTER both products are published.
# The companion never needs the anonymous REST feed in normal operation.
def update_index():
    repository = os.environ["GH_REPO"]
    pages = json.loads(gh("api", "repos/{owner}/{repo}/releases?per_page=100", "--paginate", "--slurp"))
    rows = []
    for page in pages:
        for r in page:
            tag = r["tag_name"]
            if r["draft"] or not re.fullmatch(r"(?:companion-)?v\d+\.\d+\.\d+(?:-(?:alpha|beta|rc)\.\d+)?", tag):
                continue
            assets = []
            for a in r["assets"]:
                name = a["name"]
                expected = ("Sepulchers-Circle-Update-Companion-" + tag.removeprefix("companion-") + "-Linux-x64") if tag.startswith("companion-") else ("SepulcherMaps-" + tag + ".zip")
                if name != expected or not re.fullmatch(r"sha256:[0-9a-f]{64}", a.get("digest") or "") or not 0 < a["size"] <= 32 << 20:
                    continue
                url = f"https://github.com/{repository}/releases/download/{tag}/{name}"
                if a["browser_download_url"] != url:
                    continue
                assets.append({k:a[k] for k in ("name","browser_download_url","digest","size")})
            if assets:
                rows.append({"tag_name":tag,"draft":False,"prerelease":r["prerelease"],"assets":assets})
    # Never publish an incomplete index after a misleading success response.
    required = {"v"+maps, "companion-v"+companion}
    if not required.issubset({r["tag_name"] for r in rows}):
        raise SystemExit("Published releases missing verified metadata; release index not changed")
    data = json.dumps({"schema":1,"repository":repository,"releases":sorted(rows,key=lambda r:r["tag_name"])},indent=2)+"\n"
    # Contents API updates only this file; no force push, no rewrite of main.
    endpoint = "repos/{owner}/{repo}/contents/release-index.json"
    # Read directory listing rather than swallow a failed HTTP request.
    entries = json.loads(gh("api","repos/{owner}/{repo}/contents?ref=main"))
    existing = next((x for x in entries if x["name"]=="release-index.json"),None)
    if existing:
        old = json.loads(gh("api",endpoint+"?ref=main"))
        if base64.b64decode(old["content"]).decode()==data:
            print("Release index already current")
            return
    payload={"message":"Update verified public release index","branch":"main","content":base64.b64encode(data.encode()).decode()}
    if existing:
        payload["sha"]=old["sha"]
    subprocess.run(["gh","api","--method","PUT",endpoint,"--input","-"],input=json.dumps(payload),text=True,check=True)
    print("Published release index")

update_index()
