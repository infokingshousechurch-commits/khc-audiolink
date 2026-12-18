// KHC AudioLink - encryption for audio, control and sign-in traffic ("KHC secure" mode)
// Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
//
// Uses libsodium (ISC licence) only: XChaCha20-Poly1305 (IETF) authenticated encryption and
// BLAKE2b keyed hashing. Nothing here ever logs or prints a key.
//
// Keys
//   * KHC network key: 32 random bytes, shared by the KHC server and every KHC AudioLink that may use it.
//     Written as text "KHCKEY1-" + base64url (no padding). Stored in the macOS Keychain / Windows
//     Credential Manager, never in source code, settings files or logs.
//   * Group key: derived from the network key + group name + group password. Used between peers, so a
//     device that has the network key but not the group password cannot hear or join a group's audio.
//
// Wire formats
//   * UDP datagram:  "KHC1" | keyId(1) | nonce(24) | ciphertext+tag     (AD = first 5 bytes)
//   * TCP stream:    length(4, big endian) | nonce(24) | ciphertext+tag  (AD = "KHCS" | direction | seq(8))
//     The per-direction sequence number stops frames being replayed, reordered or reflected.
#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

namespace khc { namespace secure {

constexpr size_t kKeyBytes = 32;
using Key = std::array<uint8_t, kKeyBytes>;

/** Initialise libsodium. Safe to call many times. Returns false if the crypto library cannot start. */
bool init();

/** Fill with fresh random bytes from the operating system. */
Key randomKey();

/** "KHCKEY1-..." text form, for pasting into the app or storing in the Keychain. */
std::string keyToText (const Key& key);
/** Parse the text form (spaces/newlines around it are ignored). Returns false if it is not a valid key. */
bool keyFromText (const std::string& text, Key& out);

/** Short, non-secret fingerprint (8 hex chars) so people can check two devices have the same key. */
std::string keyFingerprint (const Key& key);

/** Overwrite secret memory. */
void wipe (void* p, size_t n);

/** Group key = BLAKE2b(key = network key, "khc-audiolink-group-v1" | len | group | len | password). */
Key deriveGroupKey (const Key& networkKey, const std::string& groupName, const std::string& groupPassword);

// ---------------------------------------------------------------- datagrams (UDP)
enum KeyId : uint8_t { kKeyServer = 0, kKeyGroup = 1 };
constexpr size_t kDatagramHeader   = 5;
constexpr size_t kDatagramNonce    = 24;
constexpr size_t kDatagramTag      = 16;
constexpr size_t kDatagramOverhead = kDatagramHeader + kDatagramNonce + kDatagramTag;

/** Encrypt one datagram. Returns the output length, or -1 if `cap` is too small. */
int sealDatagram (const Key& key, uint8_t keyId, const uint8_t* in, size_t n, uint8_t* out, size_t cap);
/** Which key a datagram says it uses, or -1 if it is not a KHC secure datagram (e.g. plain SonoBus). */
int datagramKeyId (const uint8_t* in, size_t n);
/** Decrypt + authenticate. Returns the plaintext length, or -1 if it was forged, damaged or used another key. */
int openDatagram (const Key& key, const uint8_t* in, size_t n, uint8_t* out, size_t cap);

// ---------------------------------------------------------------- TCP sign-in / control channel
/** Process-wide key for TCP connections created from now on (nullptr = plain, compatible mode). */
void setStreamKey (const Key* key);
bool streamKeyEnabled();

class StreamCipher
{
public:
    /** New per-connection cipher using the current stream key, or nullptr in plain mode. */
    static std::shared_ptr<StreamCipher> createIfEnabled (bool isServerSide);
    StreamCipher (const Key& key, bool isServerSide);
    ~StreamCipher();

    /** Encrypt bytes to send as one frame (appended to `out`). Thread-safe. */
    void seal (const uint8_t* data, size_t n, std::vector<uint8_t>& out);
    /** Feed received bytes; complete frames are decrypted and appended to `plain`.
        Returns false if a frame fails authentication: the connection must then be closed. */
    bool open (const uint8_t* data, size_t n, std::vector<uint8_t>& plain);

    static constexpr size_t kMaxFrame = 1 << 20;

private:
    Key key_;
    uint8_t sendDir_, recvDir_;
    uint64_t sendSeq_ = 0, recvSeq_ = 0;
    std::vector<uint8_t> inbuf_;
    std::mutex sendMutex_;
};

}} // namespace khc::secure
