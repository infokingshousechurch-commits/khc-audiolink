#!/bin/bash
# KHC AudioLink - copy every third-party licence text into khc/licenses/
# so it can be shipped with each build and shown in the app.
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="${KHC_THIRDPARTY_SRC:-$REPO/../thirdparty-src}"
OUT="$REPO/khc/licenses"
mkdir -p "$OUT"

cp_lic() { # name source
  if [ -f "$2" ]; then cp "$2" "$OUT/$1"; echo "ok   $1"; else echo "MISSING $1 ($2)"; exit 1; fi
}

cp_lic SonoBus-GPL-3.0.txt                 "$REPO/LICENSE"
cp_lic SonoBus-GPL-section7-exception.txt  "$REPO/LICENSE_EXCEPTION"
cp_lic JUCE-LICENSE.md                     "$REPO/subdeps/juce/LICENSE.md"
cp_lic JUCE-ASIO-LICENSE.txt               "$REPO/subdeps/juce/modules/juce_audio_devices/native/asio/LICENSE.txt"
cp_lic AOO-LICENSE.txt                     "$REPO/subdeps/aoo/LICENSE"
cp_lic oscpack-LICENSE.txt                 "$REPO/subdeps/aoo/deps/oscpack/LICENSE"
cp_lic ff_meters-LICENSE.md                "$REPO/subdeps/ff_meters/LICENSE.md"
cp_lic nlohmann_json-LICENSE.MIT           "$REPO/subdeps/nlohmann_json/LICENSE.MIT"

# Opus and libsodium: read from the verified source tarballs
for t in "opus-1.6.1.tar.gz:opus-1.6.1/COPYING:Opus-COPYING.txt" \
         "libsodium-1.0.22.tar.gz:libsodium-1.0.22/LICENSE:libsodium-LICENSE.txt"; do
  IFS=: read -r tarball member name <<<"$t"
  tar xzf "$SRC/$tarball" -O "$member" > "$OUT/$name" && echo "ok   $name"
done

# Licence files of libraries bundled inside JUCE
J="$REPO/subdeps/juce/modules"
for p in \
  "juce_audio_devices/native/oboe/LICENSE:JUCE-dep-Oboe-Apache-2.0.txt" \
  "juce_audio_formats/codecs/flac/Flac Licence.txt:JUCE-dep-FLAC.txt" \
  "juce_audio_formats/codecs/oggvorbis/Ogg Vorbis Licence.txt:JUCE-dep-OggVorbis.txt" \
  "juce_graphics/image_formats/pnglib/LICENSE:JUCE-dep-libpng.txt" \
  "juce_graphics/fonts/harfbuzz/COPYING:JUCE-dep-HarfBuzz.txt" \
  "juce_graphics/unicode/sheenbidi/LICENSE:JUCE-dep-SheenBidi-Apache-2.0.txt" \
  "juce_audio_plugin_client/AU/AudioUnitSDK/LICENSE.txt:JUCE-dep-AudioUnitSDK-Apache-2.0.txt" \
  "juce_audio_processors_headless/format_types/VST3_SDK/LICENSE.txt:JUCE-dep-VST3-SDK-MIT.txt" \
  "juce_audio_processors_headless/format_types/LV2_SDK/lv2/COPYING:JUCE-dep-LV2-ISC.txt" \
  "juce_javascript/choc/LICENSE.md:JUCE-dep-CHOC-ISC.md" ; do
  IFS=: read -r rel name <<<"$p"
  cp_lic "$name" "$J/$rel"
done
echo "Licence texts collected in $OUT"
