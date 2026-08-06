# Releasing VibeShot for macOS

## Prerequisites

- Xcode with Developer ID signing configured
- `~/.max_dev_config.json` with Apple API credentials (`apple_key_id`, `apple_issuer_id`, `apple_key_path`)
- Sparkle EdDSA signing key (generated once, stored in Keychain)
- `gh` CLI authenticated with GitHub
- PersonalWebsite repo cloned at the path configured in `WEBSITE_APPCAST_PATH`

## Steps

### 1. Bump the version

In `VibeShotMac/Info.plist`, update:

- `CFBundleShortVersionString` — display version (e.g. `1.1`)
- `CFBundleVersion` — build number (e.g. `2`)

### 2. Build, sign, notarize

```bash
make release-mac
```

This will:
1. Generate the Xcode project from `project.yml`
2. Archive the macOS app with Release config + Developer ID signing
3. Export the archive as a signed `.app`
4. Package into `build/releases/VibeShot.dmg`
5. Submit to Apple for **notarization** (waits for approval)
6. **Staple** the notarization ticket to the DMG

### 3. Publish

```bash
make publish-mac
```

This will:
1. Sign the DMG with Sparkle's EdDSA key
2. Update the **appcast.xml** in the PersonalWebsite repo (signature, file size, download URL)
3. Create a **GitHub Release** (tag `vX.X`) and upload the DMG

### 4. Deploy the website

```bash
cd /path/to/PersonalWebsite
git add public/apps/prettyshot/appcast.xml
git commit -m "chore: update VibeShot appcast for vX.X"
git push
```

Vercel auto-deploys on push. Once live, existing users receive the update via Sparkle.

## How auto-updates work

- VibeShot includes [Sparkle 2](https://sparkle-project.org/) for macOS auto-updates
- On launch, Sparkle fetches `https://maxmannstein.com/apps/prettyshot/appcast.xml`
- If the appcast contains a newer `sparkle:version` than the running app's `CFBundleVersion`, Sparkle offers the update
- The DMG is downloaded from GitHub Releases, verified with EdDSA signature, and installed

## Direct download URL

The DMG is always named `VibeShot.dmg` (no version in filename) so this URL always points to the latest release:

```
https://github.com/vibelabsdotto/VibeShot/releases/latest/download/VibeShot.dmg
```

## Quick reference

| What | Where |
|------|-------|
| Version config | `VibeShotMac/Info.plist` |
| Sparkle config | `VibeShotMac/Info.plist` (SUFeedURL, SUPublicEDKey) |
| Appcast | `PersonalWebsite/public/apps/prettyshot/appcast.xml` |
| DMG output | `build/releases/VibeShot.dmg` |
| GitHub Releases | `github.com/vibelabsdotto/VibeShot/releases` |
| Apple API creds | `~/.max_dev_config.json` |
| EdDSA keys | macOS Keychain (managed by Sparkle's `generate_keys`) |
