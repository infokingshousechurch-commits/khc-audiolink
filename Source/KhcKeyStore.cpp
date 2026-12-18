// KHC AudioLink - key storage for the KHC network key (Windows Credential Manager; no storage elsewhere).
// Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
// (macOS / iOS use KhcKeyStoreMac.mm instead of this file.)
#include "KhcKeyStore.h"

#if defined(_WIN32)
#include <windows.h>
#include <wincred.h>
#include <vector>
#pragma comment(lib, "advapi32.lib")

namespace khc { namespace keystore {
static const wchar_t* kTarget = L"KHC AudioLink secure key";
bool available() { return true; }
bool exists()
{
    PCREDENTIALW c = nullptr;
    if (!CredReadW(kTarget, CRED_TYPE_GENERIC, 0, &c)) return false;
    CredFree(c);
    return true;
}
bool load (std::string& out)
{
    PCREDENTIALW c = nullptr;
    if (!CredReadW(kTarget, CRED_TYPE_GENERIC, 0, &c)) return false;
    out.assign((const char*)c->CredentialBlob, c->CredentialBlobSize);
    SecureZeroMemory(c->CredentialBlob, c->CredentialBlobSize);
    CredFree(c);
    return true;
}
bool store (const std::string& text)
{
    std::vector<char> blob(text.begin(), text.end());
    CREDENTIALW c = {};
    c.Type = CRED_TYPE_GENERIC;
    c.TargetName = const_cast<LPWSTR>(kTarget);
    c.CredentialBlobSize = (DWORD)blob.size();
    c.CredentialBlob = (LPBYTE)blob.data();
    c.Persist = CRED_PERSIST_LOCAL_MACHINE;
    c.UserName = const_cast<LPWSTR>(L"network-key");
    BOOL ok = CredWriteW(&c, 0);
    SecureZeroMemory(blob.data(), blob.size());
    return ok == TRUE;
}
bool remove() { return CredDeleteW(kTarget, CRED_TYPE_GENERIC, 0) || GetLastError() == ERROR_NOT_FOUND; }
}}

#elif !defined(__APPLE__)
namespace khc { namespace keystore {
bool available() { return false; }
bool exists() { return false; }
bool load (std::string&) { return false; }
bool store (const std::string&) { return false; }
bool remove() { return true; }
}}
#endif
