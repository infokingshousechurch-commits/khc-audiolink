#!/usr/bin/env python3
# KHC AudioLink test helper: write a clean, isolated settings file for one test client.
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# Safety: test clients run with their own HOME folder, so the real settings of the SonoBus
# app installed on this Mac are never read or changed. Output devices that could reach the
# church system (the Behringer WING's USB outputs feed the speakers; NDI goes on the network)
# are refused.
#
# usage: make_test_settings.py <out.settings> <input device> <output device> [mute_send 0|1] [mute_recv 0|1]
import sys
from xml.sax.saxutils import quoteattr

FORBIDDEN_OUTPUTS = {"WING", "NDI Audio", "Multi-Output Device", "Logic NDI Output"}

out, indev, outdev = sys.argv[1:4]
mute_send = len(sys.argv) > 4 and sys.argv[4] == "1"
mute_recv = len(sys.argv) > 5 and sys.argv[5] == "1"
if outdev in FORBIDDEN_OUTPUTS:
    sys.exit(f"refusing: test output device '{outdev}' could reach the church system")

params = {
    "dry": 0.0,               # no local input monitoring (the test tone must only arrive via the network)
    "reconnectlast": 0.0,     # never auto-join a previous room
    "mastsendmute": 1.0 if mute_send else 0.0,
    "mastrecvmute": 1.0 if mute_recv else 0.0,
}
param_xml = "\n".join(f'      <PARAM id="{k}" value="{v}"/>' for k, v in params.items())
xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<PROPERTIES>
  <VALUE name="filterStateXML">
    <SonoBusAoO>
{param_xml}
    </SonoBusAoO>
  </VALUE>
  <VALUE name="audioSetup">
    <DEVICESETUP deviceType="CoreAudio" audioOutputDeviceName={quoteattr(outdev)} audioInputDeviceName={quoteattr(indev)}
                 audioDeviceRate="48000.0" audioDeviceBufferSize="256" audioDeviceInChans="11" audioDeviceOutChans="11"/>
  </VALUE>
  <VALUE name="shouldCheckForNewVersion" val="0"/>
</PROPERTIES>
"""
with open(out, "w", encoding="utf-8") as f:
    f.write(xml)
print(f"wrote {out}: in='{indev}' out='{outdev}' mute_send={mute_send} mute_recv={mute_recv}")
