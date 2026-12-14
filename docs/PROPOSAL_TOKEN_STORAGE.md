# Proposal: keep the refresh token in Keystore / Keychain

Status: proposal. Nothing is built; no plugin has been added.

## Today
`user://online_session.json` holds the refresh token in plain text, in the app's private storage. Android backup is
switched off in both export presets. Someone with root access, a jailbreak or a device image can read the token and
use that player's account (scores, cloud save, name, delete). There is no payment data behind it.

## Options
| Option | Protects against | Cost |
|---|---|---|
| A. Leave as is | other apps (sandbox) | none |
| B. Encrypt the file with a key derived in GDScript | casual reading only; key and data sit in the same app | small, little value |
| C. Own small native plugin: AES-GCM with a non-exportable Android Keystore key; iOS Keychain item with `ThisDeviceOnly` | copying the file or a device image | 1 to 2 days plus device tests; iOS needs macOS and Xcode |
| D. Third-party Godot plugin | as C | no maintained plugin for Godot 4.5 covering both platforms was found (short web search, December 2026) |

## Recommendation
C, when the online features are about to ship. GDScript side: a `TokenStore` with `read/write/delete`, the current
file as fallback where the plugin is missing (desktop, tests), and a one-time move of an existing token out of the
file. The revision number and seeds stay in the file.

Points to decide before building:
- iOS keeps Keychain items after an uninstall. A reinstalled game would find the old guest account again. Keep that,
  or delete the item on first start.
- The Android build must use the Gradle build so the plugin can be included.
