# Versioning

One source of truth: a git tag `vMAJOR.MINOR.PATCH` (for example `v1.0.0`). Everything else is derived from it.

## Identifiers

| Thing | Value | Notes |
|---|---|---|
| Application id (Android `package/unique_name`) | `com.pulsepop.game` | Permanent once the app is published on Google Play; cannot be changed or reused. Keep unless the publisher decides otherwise **before** the first upload. |
| iOS bundle identifier | `com.pulsepop.game` | Cannot change after the first build upload to App Store Connect. |
| App name | `Pulse Pop` | |

## Two numbers per release

| Purpose | Android | iOS | Godot export option (`export_presets.cfg`) |
|---|---|---|---|
| Human readable version (semantic version) | `versionName` = `1.0.0` | `CFBundleShortVersionString` = `1.0.0` | `version/name` (Android), `application/short_version` (iOS) |
| Machine build number (integer, must always increase) | `versionCode` | `CFBundleVersion` | `version/code` (Android), `application/version` (iOS) |

Rules from the stores: Google Play requires every upload to have a larger `versionCode` than any earlier upload and a value of at most
2,100,000,000 (stated on the "Create and set up your app" Play Console help page, read 2026-12-14). Apple requires the
`CFBundleVersion` of every upload for the same version string to be larger than the previous one, and a new `CFBundleShortVersionString` for every release that goes to review.

## Semantic version (name)

`MAJOR.MINOR.PATCH`
- MAJOR: save format breaks or a different game concept (rare).
- MINOR: new content or features (modes, stones, languages).
- PATCH: bug fixes and balance changes without new features.
Pre-releases use a suffix on the tag only, for example `v1.1.0-rc.1`; the store name never carries the suffix.

## Integer build code

```
build_code = MAJOR * 10_000_000 + MINOR * 100_000 + PATCH * 1_000 + BUILD
```

`BUILD` (0 to 999) is the re-upload counter for the same version name: 0 for the first upload, 1 when the same `1.0.0` has to be uploaded
again (store rejection, signing fix). Limits: MINOR 0 to 99, PATCH 0 to 99, BUILD 0 to 999, MAJOR 0 to 209. The maximum stays under Google's 2,100,000,000.

| Version | BUILD | `versionCode` / `CFBundleVersion` |
|---|---|---|
| 1.0.0 | 0 | 10000000 |
| 1.0.0 | 1 (re-upload) | 10000001 |
| 1.0.1 | 0 | 10001000 |
| 1.2.0 | 0 | 10200000 |
| 2.0.0 | 0 | 20000000 |

The current `export_presets.cfg` still holds the development values (`version/code=1`, `version/name="0.1.0"`). Set them to `1.0.0` and
`10000000` as part of the release commit if the CI step below is not used.

## Tagging

1. Update `CHANGELOG.md` for the version.
2. Commit, then tag: `git tag -a v1.0.0 -m "Pulse Pop 1.0.0"` and `git push origin v1.0.0`.
3. A tag is never moved or deleted after a store upload. A fix is a new tag (`v1.0.1`) or a re-upload with a higher BUILD of the same name
   (tag `v1.0.0-b1`; the part after `-b` is the BUILD number).

Tag grammar understood by the derivation below: `v<MAJOR>.<MINOR>.<PATCH>` optionally followed by `-b<BUILD>`; any other suffix such as `-rc.1` is
treated as a test build and must not be uploaded to a production track.

## How CI derives the numbers

The release workflows live in `.github/workflows/` (owned separately from this document; at the time of writing they are marked untested and
do not yet derive versions). The derivation they should run before `godot --export-release` is:

```bash
#!/usr/bin/env bash
# usage: tools/version_from_tag.sh v1.0.0   (prints NAME and CODE)
set -euo pipefail
tag="${1#v}"
build=0
if [[ "$tag" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)(-b([0-9]+))?$ ]]; then
  major=${BASH_REMATCH[1]}; minor=${BASH_REMATCH[2]}; patch=${BASH_REMATCH[3]}; build=${BASH_REMATCH[5]:-0}
else
  echo "tag '$1' is not vMAJOR.MINOR.PATCH[-bN]" >&2; exit 1
fi
(( minor < 100 && patch < 100 && build < 1000 && major < 210 )) || { echo "component out of range" >&2; exit 1; }
echo "NAME=${major}.${minor}.${patch}"
echo "CODE=$(( major * 10000000 + minor * 100000 + patch * 1000 + build ))"
```

Then write the two values into `export_presets.cfg` (for example with `sed -i` on `version/name`, `version/code`,
`application/short_version`, `application/version`) before exporting, in the CI job only; do not commit the generated values back on every build.
On a pull request or branch build without a tag, use `NAME=0.0.0-dev` and `CODE=1` and never upload that to a store.
(`tools/version_from_tag.sh` is shown here as the proposed script; it is not part of the repository yet, because `tools/*.sh` belongs to the
CI owner. Add it there if you adopt this scheme.)

## Release checklist (versions only)

- [ ] `CHANGELOG.md` and `docs/STORE_LISTING.md` "What's new" match the tag.
- [ ] Tag name, `versionName`, `CFBundleShortVersionString` all read the same `MAJOR.MINOR.PATCH`.
- [ ] `versionCode` / `CFBundleVersion` is higher than the last upload on that store.
- [ ] Application id and bundle id are `com.pulsepop.game` (or the publisher's chosen id, identical in `export_presets.cfg`, Play Console and App Store Connect).
- [ ] Save-file version in the game was bumped if the save format changed in this release (see `scripts/systems/save_data.gd`).
