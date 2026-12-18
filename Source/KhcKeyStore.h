// KHC AudioLink - safe storage for the KHC network key.
// Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
//   macOS / iOS : Keychain (generic password, service "KHC AudioLink secure key")
//   Windows     : Credential Manager (generic credential "KHC AudioLink secure key")
//   others      : not stored (the key must be pasted again after each start)
// The key text is never written to settings files or logs.
#pragma once
#include <string>

namespace khc { namespace keystore {

constexpr const char* kService = "KHC AudioLink secure key";
constexpr const char* kAccount = "network-key";

bool available();                       // can this platform store keys?
bool exists();                          // is a key stored? (does not read the secret)
bool load (std::string& keyTextOut);    // read the key text
bool store (const std::string& keyText);
bool remove();

}} // namespace khc::keystore
