<img src="images/khc_brand_strip.png" alt="KHC AudioLink — King's House Church" height="44">

# KHC AudioLink

Real-time network audio for King's House Church (KHC): remote musicians, singers, worship leaders
and engineers connected live to each other and to the church's Behringer WING / vMix setup.

KHC AudioLink is a **modified version of [SonoBus](https://github.com/sonosaurus/sonobus)**
by Jesse Chappell (Sonosaurus LLC), which is free software under the GNU GPL v3 (or later) with an
app-store exception. KHC AudioLink is released under the **same licence**. See `NOTICE.md`.

> Status (14 Dec 2026): KHC name/logo, auto-reconnect, **encrypted mode** (Phase 6) and a Mac installer are done.
> Compatible mode (for the SonoBus phone app) is NOT encrypted.

## Download

Get the Mac app from the [Releases page](https://github.com/infokingshousechurch-commits/khc-audiolink/releases).
It is not registered with Apple, so the first time you open it, macOS asks you to allow it in
System Settings > Privacy & Security > **Open Anyway**.

## Where things are

| Path | What |
|---|---|
| `Source/`, `server/`, `CMakeLists.txt` | Upstream SonoBus code (branch `aoofreshest`, commit c07dc69) |
| `subdeps/` | Pinned copies, included in full here (AOO already has the KHC patch): AOO, JUCE 8 (essej fork), ff_meters, nlohmann/json |
| `khc/` | Everything KHC adds: scripts, docs, licence texts, (later) branding and server/dashboard |
| `khc/scripts/build-deps-macos.sh` | Builds Opus 1.6.1 + libsodium 1.0.22 from checked source |
| `khc/scripts/build-macos.sh` | One-command macOS build |
| `khc/scripts/collect-licenses.sh` | Gathers all third-party licence texts into `khc/licenses/` |
| `THIRD_PARTY_LICENSES.md` | List of every component and its licence |
| `CHANGES-KHC.md` | What KHC changed compared with upstream SonoBus |

Git: branch `khc/main`; remote `upstream` = github.com/sonosaurus/sonobus.
Source tarballs (Opus, libsodium) live in `../thirdparty-src/`. Build output goes to
`/Volumes/LOGIC DRIVE/KHC_AudioLink_build/` because the internal disk is nearly full.

## Build on macOS

Needs (all free): Xcode Command Line Tools, Homebrew, then `brew install cmake ninja minisign`.
Full Xcode is only needed later for iOS.

```bash
khc/scripts/build-macos.sh
```

Debug build: `khc/scripts/build-macos.sh debug`. Windows, Linux and Android build steps are added in Phase 3.

## Names and logos

The GPL covers the code, not names or logos. "KHC", "King's House Church", "KHC AudioLink" and the
KHC logo belong to King's House Church. "SonoBus" and its logo belong to their owner; KHC AudioLink
does not use the SonoBus logo or present itself as SonoBus. Anyone may use this code under the GPL,
but forks for other churches should use their own name and branding.

## Source code offer

Every build of KHC AudioLink given to anyone must come with, or point to, the exact matching source code
(this repository at the release tag, plus the pinned submodules and the Opus/libsodium tarballs).
