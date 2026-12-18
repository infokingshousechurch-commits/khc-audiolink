// KHC AudioLink - encryption for audio, control and sign-in traffic. See khc_secure.h.
// Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#include "khc_secure.h"

#include <sodium.h>
#include <atomic>
#include <cstring>

namespace khc { namespace secure {

static const char* kKeyPrefix = "KHCKEY1-";

bool init()
{
    static std::atomic<int> state { 0 }; // 0 = not yet, 1 = ok, -1 = failed
    int s = state.load();
    if (s != 0) return s > 0;
    s = sodium_init() >= 0 ? 1 : -1;  // sodium_init is itself thread-safe
    state.store(s);
    return s > 0;
}

void wipe (void* p, size_t n) { if (p && n) sodium_memzero(p, n); }

Key randomKey()
{
    init();
    Key k;
    randombytes_buf(k.data(), k.size());
    return k;
}

std::string keyToText (const Key& key)
{
    init();
    char b64[sodium_base64_ENCODED_LEN(kKeyBytes, sodium_base64_VARIANT_URLSAFE_NO_PADDING)];
    sodium_bin2base64(b64, sizeof(b64), key.data(), key.size(), sodium_base64_VARIANT_URLSAFE_NO_PADDING);
    std::string out = std::string(kKeyPrefix) + b64;
    wipe(b64, sizeof(b64));
    return out;
}

bool keyFromText (const std::string& textIn, Key& out)
{
    init();
    size_t a = textIn.find_first_not_of(" \t\r\n");
    size_t b = textIn.find_last_not_of(" \t\r\n");
    if (a == std::string::npos) return false;
    std::string text = textIn.substr(a, b - a + 1);
    const size_t plen = strlen(kKeyPrefix);
    if (text.size() <= plen || text.compare(0, plen, kKeyPrefix) != 0) { wipe(&text[0], text.size()); return false; }
    Key k;
    size_t binlen = 0;
    const char* end = nullptr;
    int r = sodium_base642bin(k.data(), k.size(), text.c_str() + plen, text.size() - plen,
                              nullptr, &binlen, &end, sodium_base64_VARIANT_URLSAFE_NO_PADDING);
    bool ok = (r == 0 && binlen == kKeyBytes && end == text.c_str() + text.size());
    if (ok) out = k;
    wipe(k.data(), k.size());
    wipe(&text[0], text.size());
    return ok;
}

std::string keyFingerprint (const Key& key)
{
    init();
    uint8_t h[4];
    static const char ctx[] = "khc-audiolink-fingerprint-v1";
    crypto_generichash(h, sizeof(h), (const uint8_t*)ctx, sizeof(ctx) - 1, key.data(), key.size());
    char hex[9];
    sodium_bin2hex(hex, sizeof(hex), h, sizeof(h));
    return std::string(hex);
}

static void appendLenPrefixed (crypto_generichash_state& st, const std::string& s)
{
    uint8_t len[4] = { (uint8_t)(s.size() >> 24), (uint8_t)(s.size() >> 16), (uint8_t)(s.size() >> 8), (uint8_t)s.size() };
    crypto_generichash_update(&st, len, 4);
    crypto_generichash_update(&st, (const uint8_t*)s.data(), s.size());
}

Key deriveGroupKey (const Key& networkKey, const std::string& groupName, const std::string& groupPassword)
{
    init();
    crypto_generichash_state st;
    crypto_generichash_init(&st, networkKey.data(), networkKey.size(), kKeyBytes);
    static const char ctx[] = "khc-audiolink-group-v1";
    crypto_generichash_update(&st, (const uint8_t*)ctx, sizeof(ctx) - 1);
    appendLenPrefixed(st, groupName);
    appendLenPrefixed(st, groupPassword);
    Key out;
    crypto_generichash_final(&st, out.data(), out.size());
    wipe(&st, sizeof(st));
    return out;
}

// ---------------------------------------------------------------- datagrams

int sealDatagram (const Key& key, uint8_t keyId, const uint8_t* in, size_t n, uint8_t* out, size_t cap)
{
    if (cap < n + kDatagramOverhead) return -1;
    out[0] = 'K'; out[1] = 'H'; out[2] = 'C'; out[3] = '1'; out[4] = keyId;
    uint8_t* nonce = out + kDatagramHeader;
    randombytes_buf(nonce, kDatagramNonce);
    unsigned long long clen = 0;
    crypto_aead_xchacha20poly1305_ietf_encrypt(out + kDatagramHeader + kDatagramNonce, &clen, in, n,
                                               out, kDatagramHeader, nullptr, nonce, key.data());
    return (int)(kDatagramHeader + kDatagramNonce + clen);
}

int datagramKeyId (const uint8_t* in, size_t n)
{
    if (n < kDatagramOverhead) return -1;
    if (in[0] != 'K' || in[1] != 'H' || in[2] != 'C' || in[3] != '1') return -1;
    return in[4];
}

int openDatagram (const Key& key, const uint8_t* in, size_t n, uint8_t* out, size_t cap)
{
    if (datagramKeyId(in, n) < 0) return -1;
    size_t clen = n - kDatagramHeader - kDatagramNonce;
    if (cap < clen - kDatagramTag) return -1;
    unsigned long long plen = 0;
    if (crypto_aead_xchacha20poly1305_ietf_decrypt(out, &plen, nullptr,
                                                   in + kDatagramHeader + kDatagramNonce, clen,
                                                   in, kDatagramHeader, in + kDatagramHeader, key.data()) != 0)
        return -1;
    return (int)plen;
}

// ---------------------------------------------------------------- TCP stream

static std::mutex g_streamKeyMutex;
static Key g_streamKey;
static bool g_streamKeyOn = false;

void setStreamKey (const Key* key)
{
    init();
    std::lock_guard<std::mutex> lk(g_streamKeyMutex);
    if (key) { g_streamKey = *key; g_streamKeyOn = true; }
    else     { wipe(g_streamKey.data(), g_streamKey.size()); g_streamKeyOn = false; }
}

bool streamKeyEnabled()
{
    std::lock_guard<std::mutex> lk(g_streamKeyMutex);
    return g_streamKeyOn;
}

std::shared_ptr<StreamCipher> StreamCipher::createIfEnabled (bool isServerSide)
{
    std::lock_guard<std::mutex> lk(g_streamKeyMutex);
    if (!g_streamKeyOn) return nullptr;
    return std::make_shared<StreamCipher>(g_streamKey, isServerSide);
}

StreamCipher::StreamCipher (const Key& key, bool isServerSide)
    : key_(key), sendDir_(isServerSide ? 'S' : 'C'), recvDir_(isServerSide ? 'C' : 'S')
{
    init();
}

StreamCipher::~StreamCipher()
{
    wipe(key_.data(), key_.size());
    if (!inbuf_.empty()) wipe(inbuf_.data(), inbuf_.size());
}

static void makeAd (uint8_t ad[13], uint8_t dir, uint64_t seq)
{
    ad[0] = 'K'; ad[1] = 'H'; ad[2] = 'C'; ad[3] = 'S'; ad[4] = dir;
    for (int i = 0; i < 8; ++i) ad[5 + i] = (uint8_t)(seq >> (56 - 8 * i));
}

void StreamCipher::seal (const uint8_t* data, size_t n, std::vector<uint8_t>& out)
{
    std::lock_guard<std::mutex> lk(sendMutex_);
    const size_t clen = n + crypto_aead_xchacha20poly1305_ietf_ABYTES;
    const size_t start = out.size();
    out.resize(start + 4 + crypto_aead_xchacha20poly1305_ietf_NPUBBYTES + clen);
    uint8_t* p = out.data() + start;
    p[0] = (uint8_t)(clen >> 24); p[1] = (uint8_t)(clen >> 16); p[2] = (uint8_t)(clen >> 8); p[3] = (uint8_t)clen;
    uint8_t* nonce = p + 4;
    randombytes_buf(nonce, crypto_aead_xchacha20poly1305_ietf_NPUBBYTES);
    uint8_t ad[13];
    makeAd(ad, sendDir_, sendSeq_++);
    unsigned long long written = 0;
    crypto_aead_xchacha20poly1305_ietf_encrypt(nonce + crypto_aead_xchacha20poly1305_ietf_NPUBBYTES, &written,
                                               data, n, ad, sizeof(ad), nullptr, nonce, key_.data());
}

bool StreamCipher::open (const uint8_t* data, size_t n, std::vector<uint8_t>& plain)
{
    inbuf_.insert(inbuf_.end(), data, data + n);
    const size_t nb = crypto_aead_xchacha20poly1305_ietf_NPUBBYTES;
    size_t pos = 0;
    bool ok = true;
    while (inbuf_.size() - pos >= 4) {
        const uint8_t* p = inbuf_.data() + pos;
        size_t clen = ((size_t)p[0] << 24) | ((size_t)p[1] << 16) | ((size_t)p[2] << 8) | p[3];
        if (clen < crypto_aead_xchacha20poly1305_ietf_ABYTES || clen > kMaxFrame) { ok = false; break; }
        if (inbuf_.size() - pos < 4 + nb + clen) break; // wait for the rest of the frame
        uint8_t ad[13];
        makeAd(ad, recvDir_, recvSeq_);
        size_t at = plain.size();
        plain.resize(at + clen - crypto_aead_xchacha20poly1305_ietf_ABYTES);
        unsigned long long plen = 0;
        if (crypto_aead_xchacha20poly1305_ietf_decrypt(plain.data() + at, &plen, nullptr, p + 4 + nb, clen,
                                                       ad, sizeof(ad), p + 4, key_.data()) != 0) {
            plain.resize(at);
            ok = false;
            break;
        }
        ++recvSeq_;
        pos += 4 + nb + clen;
    }
    if (!ok) { wipe(inbuf_.data(), inbuf_.size()); inbuf_.clear(); return false; }
    inbuf_.erase(inbuf_.begin(), inbuf_.begin() + (long)pos);
    return true;
}

}} // namespace khc::secure
