// KHC AudioLink - Keychain storage for the KHC network key (macOS / iOS). GPL-3.0-or-later.
// Copyright (C) 2026 King's House Church.
#include "KhcKeyStore.h"
#import <Foundation/Foundation.h>
#import <Security/Security.h>

namespace khc { namespace keystore {

static NSMutableDictionary* baseQuery()
{
    // works with or without ARC
    return [NSMutableDictionary dictionaryWithDictionary:@{ (__bridge id)kSecClass:       (__bridge id)kSecClassGenericPassword,
               (__bridge id)kSecAttrService: [NSString stringWithUTF8String:kService],
               (__bridge id)kSecAttrAccount: [NSString stringWithUTF8String:kAccount] }];
}

bool available() { return true; }

bool exists()
{
    @autoreleasepool {
        NSMutableDictionary* q = baseQuery();
        q[(__bridge id)kSecReturnAttributes] = @YES;   // attributes only: no access prompt
        q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
        CFTypeRef res = NULL;
        OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &res);
        if (res) CFRelease(res);
        return st == errSecSuccess;
    }
}

bool load (std::string& out)
{
    @autoreleasepool {
        NSMutableDictionary* q = baseQuery();
        q[(__bridge id)kSecReturnData] = @YES;
        q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
        CFTypeRef res = NULL;
        OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &res);
        if (st != errSecSuccess || !res) return false;
        NSData* d = (NSData*)CFBridgingRelease(res);
        out.assign((const char*)d.bytes, d.length);
        return true;
    }
}

bool store (const std::string& text)
{
    @autoreleasepool {
        NSData* d = [NSData dataWithBytes:text.data() length:text.size()];
        NSMutableDictionary* q = baseQuery();
        OSStatus st = SecItemUpdate((__bridge CFDictionaryRef)q, (__bridge CFDictionaryRef)@{ (__bridge id)kSecValueData: d });
        if (st == errSecItemNotFound) {
            q[(__bridge id)kSecValueData] = d;
            q[(__bridge id)kSecAttrLabel] = [NSString stringWithUTF8String:kService];
            q[(__bridge id)kSecAttrDescription] = @"KHC AudioLink encryption key (King's House Church)";
            st = SecItemAdd((__bridge CFDictionaryRef)q, NULL);
        }
        return st == errSecSuccess;
    }
}

bool remove()
{
    @autoreleasepool {
        OSStatus st = SecItemDelete((__bridge CFDictionaryRef)baseQuery());
        return st == errSecSuccess || st == errSecItemNotFound;
    }
}

}} // namespace khc::keystore
