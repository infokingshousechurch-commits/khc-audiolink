# KHC changes compared with upstream SonoBus

Upstream base: github.com/sonosaurus/sonobus, branch `aoofreshest`, commit c07dc69 (4 Sep 2026).

## Phase 2 (13 Dec 2026)
- New branch `khc/main`; submodules pinned as upstream pins them.
- Added (new files only, no upstream file changed): `KHC_README.md`, `NOTICE.md`, `THIRD_PARTY_LICENSES.md`,
  `CHANGES-KHC.md`, `khc/scripts/` (build-deps-macos.sh, build-macos.sh, collect-licenses.sh),
  `khc/licenses/` (third-party licence texts + AGPL-3.0 text).
- Build change (by command-line option, not file edit): Opus is built from the official 1.6.1 source
  (`-DAOO_LOCAL_OPUS=OFF`, found via `CMAKE_PREFIX_PATH`) instead of upstream's pre-built binaries.
- Branding images (not yet used by the app): `khc/branding/` — KHC logo, `make_branding.swift`
  (copied from KHC Audio Studio, credit line made a parameter), generated splash, top-left brand strip, icons 16–1024 px.
  Plan: `../docs/Branding_Plan.md` (applied in Phase 4).

## Phase 3 (13 Dec 2026)
- **Bug fix** `Source/SonobusPluginProcessor.cpp` (`updateRemotePeerUserFormat`): upstream commit 586352b5
  (20 Jul 2026) read `onlypeer->formatIndex` while `onlypeer` is usually null -> crash as soon as a second
  person joins. Changed to `peer->formatIndex`. Marked "KHC fix" in the code. Should be reported upstream.
- Tests added: `khc/tests/` (loopback_audio_test.sh, server_restart_test.sh, make_test_settings.py, peak_freq.py).

## Phase 4 (13 Dec 2026) — KHC name, logo and look
- App renamed **KHC AudioLink** (plug-in: KHC AudioLink / KHC AudioLink Instrument), company King's House Church,
  app ID `org.kingshousechurch.audiolink`, plug-in maker code `Khcm`, LV2 URI `urn:kingshousechurch:audiolink:*` (CMakeLists.txt).
- KHC app icon (`images/khc_icon_1024.png`, `images/khc_icon_256.png`); brand strip + splash added to BinaryData.
- Top left of the main window: KHC logo + gold "KHC AudioLink" image instead of the blue "SonoBus" text (SonobusPluginEditor.cpp).
- KHC colours: charcoal background, purple buttons/sliders/highlights, gold slider knobs (SonoLookAndFeel.cpp + 10 places that used SonoBus blue).
- Own settings folder "KHC AudioLink" (Linux: ~/.config/khc-audiolink), never shared with an installed SonoBus.
- Visible "SonoBus" texts changed to "KHC AudioLink"; recordings named KHC_AudioLink_Session_….
- Minimum macOS raised to 11.0.

## Church logo colours (13 Dec 2026, night)
- Look and feel switched from charcoal to the logo palette: royal purple #24083F background, panels #32105A/#2C0C50, widgets #3D1470, fields #160428, gold #E7AB26 outlines/knobs/Connect button (dark purple text), bright purple #7A1FC2 for on/connected.
- Files: SonoLookAndFeel.cpp, PeersContainerView.cpp, ConnectView.cpp, SonobusPluginEditor.cpp. Built and checked on screen (docs/screenshots/khc_audiolink_church_colours.jpg). Not committed.

## Phase 6 (14 Dec 2026) — encryption, secure sign-in, installers
- New `khc/secure/khc_secure.{h,cpp}` (libsodium XChaCha20-Poly1305 + BLAKE2b): sealed UDP datagrams (network key to/from
  the server, group key between peers) and sealed TCP frames with per-direction counters. `khc_secure.cmake` adds it and
  libsodium to the AOO library.
- AOO patch `khc/patches/aoo-khc-secure.patch` (applied by `khc/scripts/apply-patches.sh`): client.cpp/hpp and
  tcp_server.cpp/hpp encrypt/decrypt the TCP sign-in channel when a key is set.
- `server/main.cpp`: `--secure` (key on stdin, own UDP socket, refuses unencrypted packets/connections), `--print-new-key`.
- `Source/SonobusPluginProcessor.*`: secure/compatible mode, encryption in the UDP send/receive path, group key on join,
  server-address check, counters (`KHC_AUDIOLINK_SECURE_STATS=1`). Never logs keys.
- `Source/KhcKeyStore*`: key storage in macOS Keychain / Windows Credential Manager.
- `Source/ConnectView.*`: "Encrypted (KHC secure)" switch, "KHC key..." dialog, mode explanation; default port follows the
  mode (10999 encrypted / 10998 compatible). `SonoStandaloneFilterApp.cpp`: `--secure` / `--compatible`.
- `CMakeLists.txt`: option `KHC_ENABLE_ASIO` (default ON). Tests: `secure_unit_test.cpp`, `secure_link_test.sh`;
  old tests pinned to `--compatible`; `server_restart_test.sh` has `KHC_TEST_SECURE=1`.
- Installers: `khc/scripts/package-macos.sh` (.dmg, ad-hoc signed), `khc/installer/`, `.github/workflows/khc-windows.yml`.
- Mac mini: `khc/scripts/install-secure-server-macos.sh` + `khc/server/run-secure-server.sh` (LaunchAgent on 10999).
- Offline-first (14 Dec): `VersionInfo.*` uses only `KHC_UPDATE_FEED_URL` (empty = no update check) with short timeouts;
  update check off by default under a new setting key `khcCheckForNewVersion` (`SonoStandaloneFilterWindow.h`), greyed out in
  `OptionsView.cpp` while there is no feed. AOO route lookup port 80 -> 9 (in the AOO patch). New `khc/tests/offline_lan_test.sh`
  + `no_internet.sb`.
