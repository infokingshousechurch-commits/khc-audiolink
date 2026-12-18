// KHC AudioLink - unit test for khc/secure (encryption building blocks). GPL-3.0-or-later.
// Copyright (C) 2026 King's House Church.
// Build+run: khc/tests/run_secure_unit_test.sh
#include "khc_secure.h"
#include <cstdio>
#include <cstring>
#include <vector>

using namespace khc::secure;
static int fails = 0;
#define CHECK(c, what) do { if (c) std::printf("ok   %s\n", what); else { std::printf("FAIL %s\n", what); ++fails; } } while (0)

int main()
{
    CHECK(init(), "libsodium starts");
    Key a = randomKey(), b = randomKey();
    CHECK(a != b, "two random keys differ");

    Key p; std::string t = keyToText(a);
    CHECK(t.rfind("KHCKEY1-", 0) == 0 && keyFromText("  " + t + "\n", p) && p == a, "key text round trip");
    CHECK(!keyFromText(t.substr(0, t.size() - 1), p), "truncated key text rejected");
    CHECK(!keyFromText("hello", p), "garbage key text rejected");
    CHECK(keyFingerprint(a).size() == 8 && keyFingerprint(a) != keyFingerprint(b), "fingerprints");

    const char msg[] = "/aoo/sink/1/data audio-bytes";
    uint8_t enc[256], dec[256];
    int n = sealDatagram(a, kKeyGroup, (const uint8_t*)msg, sizeof msg, enc, sizeof enc);
    CHECK(n == (int)(sizeof msg + kDatagramOverhead), "datagram sealed with expected size");
    CHECK(memmem(enc, n, "audio-bytes", 11) == nullptr, "plaintext not visible in datagram");
    CHECK(datagramKeyId(enc, n) == kKeyGroup, "key id readable");
    int m = openDatagram(a, enc, n, dec, sizeof dec);
    CHECK(m == (int)sizeof msg && memcmp(dec, msg, m) == 0, "datagram opens with right key");
    CHECK(openDatagram(b, enc, n, dec, sizeof dec) < 0, "datagram refused with wrong key");
    enc[n - 1] ^= 1;
    CHECK(openDatagram(a, enc, n, dec, sizeof dec) < 0, "tampered datagram refused");
    enc[n - 1] ^= 1; enc[4] = kKeyServer;
    CHECK(openDatagram(a, enc, n, dec, sizeof dec) < 0, "changed key id refused (header authenticated)");
    CHECK(datagramKeyId((const uint8_t*)msg, sizeof msg) < 0, "plain SonoBus packet recognised as not KHC");

    Key g1 = deriveGroupKey(a, "Sunday", "pw"), g2 = deriveGroupKey(a, "Sunday", "pw2"),
        g3 = deriveGroupKey(a, "Sunday2", "pw"), g4 = deriveGroupKey(b, "Sunday", "pw");
    CHECK(g1 == deriveGroupKey(a, "Sunday", "pw"), "group key deterministic");
    CHECK(g1 != g2 && g1 != g3 && g1 != g4 && g1 != a, "group key depends on key, group and password");
    CHECK(deriveGroupKey(a, "ab", "c") != deriveGroupKey(a, "a", "bc"), "group/password boundary unambiguous");

    // stream: client -> server, split into odd pieces
    StreamCipher cli(a, false), srv(a, true), bad(b, true);
    std::vector<uint8_t> wire, plain;
    std::string s1 = "login request", s2 = "join group Sunday password pw";
    cli.seal((const uint8_t*)s1.data(), s1.size(), wire);
    cli.seal((const uint8_t*)s2.data(), s2.size(), wire);
    bool ok = true;
    for (size_t i = 0; i < wire.size(); i += 7) ok &= srv.open(wire.data() + i, std::min<size_t>(7, wire.size() - i), plain);
    CHECK(ok && std::string(plain.begin(), plain.end()) == s1 + s2, "stream frames decrypt in pieces, in order");
    CHECK(!bad.open(wire.data(), wire.size(), plain), "stream refused with wrong key");
    { // replay of the first frame to a fresh server-side cipher after the second -> refused
        StreamCipher srv2(a, true); std::vector<uint8_t> w1, w2, out;
        StreamCipher cli2(a, false);
        cli2.seal((const uint8_t*)s1.data(), s1.size(), w1);
        cli2.seal((const uint8_t*)s2.data(), s2.size(), w2);
        CHECK(srv2.open(w1.data(), w1.size(), out) && !srv2.open(w1.data(), w1.size(), out), "replayed frame refused");
        StreamCipher srv3(a, true);
        CHECK(!srv3.open(w2.data(), w2.size(), out), "reordered frame refused");
        StreamCipher cli3(a, false);
        CHECK(!cli3.open(w1.data(), w1.size(), out), "reflected frame (wrong direction) refused");
    }
    { // plain SonoBus bytes to a secure server
        StreamCipher srv4(a, true); std::vector<uint8_t> out;
        const uint8_t plainAoo[] = { 0,0,0,20, '/','a','o','o','/','s','e','r','v','e','r','/','l','o','g','i','n',0,0,0 };
        CHECK(!srv4.open(plainAoo, sizeof plainAoo, out) || out.empty(), "plain protocol produces no plaintext");
    }
    std::printf(fails ? "FAILED (%d)\n" : "ALL PASSED\n", fails);
    return fails ? 1 : 0;
}
