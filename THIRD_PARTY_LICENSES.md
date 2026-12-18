# Third-party components

Checked 13 Dec 2026. Full licence texts: `khc/licenses/` (regenerate with `khc/scripts/collect-licenses.sh`).
All are free and open source. No paid SDKs or services are used.

| Component | Version / pin | Licence | Licence text | Shipped in |
|---|---|---|---|---|
| SonoBus | `aoofreshest` @ c07dc69 | GPL-3.0-or-later + §7 app-store exception | SonoBus-GPL-3.0.txt, SonoBus-GPL-section7-exception.txt | client, server |
| JUCE (essej fork, `sono8good`) | 8.0.14 @ b267386 | AGPL-3.0 (free option; commercial option not used) | JUCE-LICENSE.md, AGPL-3.0.txt | client |
| — Oboe (Android audio) | in JUCE | Apache-2.0 | JUCE-dep-Oboe-Apache-2.0.txt | Android client |
| — FLAC | in JUCE | BSD-3-Clause | JUCE-dep-FLAC.txt | client |
| — Ogg Vorbis | in JUCE | BSD-3-Clause | JUCE-dep-OggVorbis.txt | client |
| — libpng, zlib | in JUCE | zlib/libpng | JUCE-dep-libpng.txt | client |
| — HarfBuzz | in JUCE | Old MIT | JUCE-dep-HarfBuzz.txt | client |
| — SheenBidi | in JUCE | Apache-2.0 | JUCE-dep-SheenBidi-Apache-2.0.txt | client |
| — AudioUnitSDK | in JUCE | Apache-2.0 | JUCE-dep-AudioUnitSDK-Apache-2.0.txt | macOS AU plug-in |
| — VST3 SDK | in JUCE | MIT | JUCE-dep-VST3-SDK-MIT.txt | VST3 plug-in |
| — LV2 | in JUCE | ISC | JUCE-dep-LV2-ISC.txt | Linux LV2 plug-in |
| — CHOC / QuickJS | in JUCE | ISC / MIT | JUCE-dep-CHOC-ISC.md | client (if module linked) |
| — ASIO SDK | in JUCE | Steinberg proprietary **or GPLv3** (GPLv3 option used) | JUCE-ASIO-LICENSE.txt | Windows client |
| — jpeglib, GLEW/Mesa/Khronos, Box2D | in JUCE | IJG / BSD / MIT / zlib | see JUCE-LICENSE.md | only if those modules are linked |
| AOO (essej fork, `develop`) | @ 05a8ec9 | BSD-3-Clause style (Ritsch, Ressi) | AOO-LICENSE.txt | client, server |
| — oscpack | in AOO | MIT-style (Ross Bencina) | oscpack-LICENSE.txt | client, server |
| — md5 (Solar Designer) | in AOO | public domain | header of md5.c | client, server (to be retired for security) |
| Opus | 1.6.1 (SHA-256 checked) | BSD-3-Clause + royalty-free patent licences | Opus-COPYING.txt | client, server |
| libsodium | 1.0.22 (minisign + SHA-256 checked) | ISC | libsodium-LICENSE.txt | client, server (from Phase 6) |
| ff_meters | @ 968bb8e | BSD-3-Clause | ff_meters-LICENSE.md | client |
| nlohmann/json | @ bdbafc5 | MIT | nlohmann_json-LICENSE.MIT | client, server |
| MVerb (Martin Eastwood) | in `Source/MVerb.h` | GPL-3.0-or-later | header | client |
| Faust-generated DSP (gate, compressor, limiter, EQ, Zita reverb) | `Source/faust*.h`, `zitaRev.h`; sources `scripts/*.dsp` | GPL (GRAME architecture) / SonoBus GPL | headers | client |
| mtdm (Fons Adriaensen) | `Source/mtdm.cc` | GPL-2.0-or-later (used as GPL-3) | header | client |
| DejaVu Sans font | `Source/DejaVuSans.ttf` | Bitstream Vera / DejaVu licence | — (to add in Phase 4) | client |
| Go Noto Kurrent font | `Source/GoNotoKurrent-Regular.ttf` | SIL OFL 1.1 | — (to add in Phase 4) | client |

## Not shipped (tools only)
CMake (BSD-3), Ninja (Apache-2.0), minisign (ISC), Homebrew (BSD-2), Xcode Command Line Tools (Apple, free),
VS Code (MIT source), GitHub Desktop (MIT).

## Used beside the app, never bundled or linked
BlackHole (GPL-3.0 source; official installers © Existential Audio), NDI Tools (proprietary, free of charge —
must never be linked into KHC AudioLink), vMix 29 (commercial, already owned by KHC).

## Not used
AAX SDK (Avid), VST2 SDK, essej/aooserver (no licence), the pre-built Opus binaries in `deps/` (replaced by our own build from source).
