# Releases and updater infrastructure

Standing product requirements: [AGENTS.md](AGENTS.md). Read them before changing any addon or companion.

## Initial setup (one time)
The source archive from the earlier local v0.4.0 companion / Maps alpha.5 builds must be imported. Upload the supplied file named exactly `source-bootstrap.zip` to the root of this repository on main. Its SHA-256 must be `d119524f2e82545c437e487444075aa4a6e147d6c9d19a7a0ce61657843d01d6`. The workflow checks this digest, imports only an allowlist of known source files, validates and rebuilds everything, and commits the extracted sources into main before publishing. It removes the bootstrap source archive after a successful import. The ordinary build no longer needs it. Do not upload arbitrary replacements or rename the embedded addon package as the source archive. If branch protection prevents the import commit, an authorized maintainer should extract the archive, commit the allowlisted files through a PR, and remove the source archive.

Repository Actions must be enabled and the publishing job must be allowed `contents: write`. The workflow requests that permission only for publication; build jobs have read access. No personal access token is needed. Follow organization policy for approving workflows.

## Normal future releases
1. Work on a feature branch. Make changes to the relevant addon or companion and its tests.
2. Bump the corresponding source version: `SepulcherMaps/SepulcherMaps.toc` (and matching Lua version if applicable) or `selfupdate.go` (companion version). Update `release-request.json` to match. Keep the unchanged product's version unchanged.
3. Open a PR. The workflow runs a read-only build and validation. Merge after review and successful checks. A push changing release-request.json to main triggers automatic publishing. The Actions tab also permits a manual run on main.
4. The build validates versions, Lua syntax, Python syntax, Go tests and vet; packages exactly the addon folder and embeds it in the built Linux x64 companion. A failed build cannot publish.
5. The publish job creates drafts, checks GitHub asset size and SHA-256 metadata, then publishes. Existing published versions are not overwritten. A failed digest check leaves a draft for review; resolve the issue before deleting/retrying that draft. Keep alpha/beta releases marked prerelease.
6. The installed companion checks the public release feed. Use **Check companion / Update companion** to update the app itself; use the development channel for Maps alpha/beta updates. Only publish new versions when intentionally shipping.

## Artifact contract
| Product | Tag | Release asset |
|---|---|---|
| Maps | v0.1.0-alpha.5 | SepulcherMaps-v0.1.0-alpha.5.zip |
| Companion | companion-v0.4.0 | Sepulchers-Circle-Update-Companion-v0.4.0-Linux-x64 |
The companion self-update requires the raw ELF executable, not the tar.gz. GitHub provides the asset digest. No binary downloads or manual extraction should be required for routine updates after the initial bootstrap.

## Future addons
Register a repository and its unique addon folder in [addon-catalog.json](addon-catalog.json). Keep repositories under Sepulchers-Circle, use matching TOC versions and release ZIPs, and follow AGENTS.md. Each project can publish independently through its own CI. The companion discovers the catalog on checks; it updates installed catalog entries without requiring its own version bump. No silent installations.

## Verification
The initial CI setup is not proof that the first release exists. Confirm both release tags/assets and live updating in the installed companion. Separately test the addon in WoW Forever, especially zoom and native Edit Mode, and the companion in CachyOS/KDE. Keep release notes honest about remaining issues.
