/// The SHA-256 secure hash algorithm, as FIPS 180-4 specifies it.
///
/// OAuth's Proof Key for Code Exchange (PKCE, RFC 7636) needs one hash: the code challenge the app sends with the
/// authorisation request is the SHA-256 digest of the code verifier it keeps, encoded in base64url. The app runs on
/// macOS, Windows and Linux, and CryptoKit exists only on Apple's platforms, so rather than depend on a cryptography
/// library for that one hash, it computes it here with the Swift standard library alone.
///
/// This implementation follows the standard step by step and favours readability over speed. It isn't hardened against
/// timing attacks, which doesn't matter here: the code verifier it hashes is sent in the clear later on, in the token
/// request, so it's no secret by the time anyone could time the hash.
enum SHA256 {
    /// Computes the SHA-256 digest of a message.
    ///
    /// The whole message is hashed at once; there's no way to feed it in parts.
    ///
    /// ```swift
    /// let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
    /// let digest = SHA256.hash(Array(verifier.utf8))
    /// let challenge = Data(digest).base64EncodedString()
    ///     .replacingOccurrences(of: "+", with: "-")
    ///     .replacingOccurrences(of: "/", with: "_")
    ///     .replacingOccurrences(of: "=", with: "")
    /// // challenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"
    /// ```
    ///
    /// - Parameter message: The bytes to hash, such as a `[UInt8]`, the `utf8` view of a string, or `Data`.
    /// - Returns: The 32-byte digest.
    static func hash(_ message: some Sequence<UInt8>) -> [UInt8] {
        // §5.1.1 Padding: append a single 1 bit (the byte 0x80), then 0 bits until the length is 448 bits (56 bytes)
        // past a multiple of 512 bits (64 bytes), then the original length in bits as a 64-bit big-endian integer. The
        // padded message is a whole number of 512-bit blocks.
        var bytes = Array(message)
        let lengthInBits = UInt64(bytes.count) * 8
        bytes.append(0x80)
        while bytes.count % 64 != 56 {
            bytes.append(0x00)
        }
        for shift in stride(from: 56, through: 0, by: -8) {
            bytes.append(UInt8(truncatingIfNeeded: lengthInBits >> UInt64(shift)))
        }

        // §5.3.3 Setting the initial hash value: H0 becomes the running hash value.
        var h = initialHashValue

        // §6.2.2 SHA-256 hash computation: process the padded message one 64-byte block at a time.
        for blockStart in stride(from: 0, to: bytes.count, by: 64) {
            // §5.2.1 Parsing the message, §6.2.2 step 1: the message schedule W starts with the block's sixteen 32-bit
            // big-endian words...
            var w = [UInt32](repeating: 0, count: 64)
            for t in 0 ..< 16 {
                let i = blockStart + t * 4
                w[t] = UInt32(bytes[i]) << 24 | UInt32(bytes[i + 1]) << 16 | UInt32(bytes[i + 2]) << 8
                    | UInt32(bytes[i + 3])
            }
            // ...and continues with 48 words mixed from earlier ones, with σ0 and σ1 (§4.1.2, (4.6) and (4.7)).
            for t in 16 ..< 64 {
                let s0 = rotateRight(w[t - 15], by: 7) ^ rotateRight(w[t - 15], by: 18) ^ (w[t - 15] >> 3)
                let s1 = rotateRight(w[t - 2], by: 17) ^ rotateRight(w[t - 2], by: 19) ^ (w[t - 2] >> 10)
                w[t] = s1 &+ w[t - 7] &+ s0 &+ w[t - 16]
            }

            // §6.2.2 step 2: initialise the eight working variables with the current hash value.
            var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7]

            // §6.2.2 step 3: 64 rounds of compression, each using one constant K[t] and one schedule word W[t], with
            // Σ0, Σ1, Ch and Maj (§4.1.2, (4.2) to (4.5)).
            for t in 0 ..< 64 {
                let bigSigma1 = rotateRight(e, by: 6) ^ rotateRight(e, by: 11) ^ rotateRight(e, by: 25)
                let choose = (e & f) ^ (~e & g)
                let temp1 = hh &+ bigSigma1 &+ choose &+ roundConstants[t] &+ w[t]
                let bigSigma0 = rotateRight(a, by: 2) ^ rotateRight(a, by: 13) ^ rotateRight(a, by: 22)
                let majority = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = bigSigma0 &+ majority
                hh = g
                g = f
                f = e
                e = d &+ temp1
                d = c
                c = b
                b = a
                a = temp1 &+ temp2
            }

            // §6.2.2 step 4: add the compressed block into the hash value.
            h[0] = h[0] &+ a
            h[1] = h[1] &+ b
            h[2] = h[2] &+ c
            h[3] = h[3] &+ d
            h[4] = h[4] &+ e
            h[5] = h[5] &+ f
            h[6] = h[6] &+ g
            h[7] = h[7] &+ hh
        }

        // §6.2.2, after the last block: the digest is the eight words of the hash value, big-endian.
        return h.flatMap { word in
            [24, 16, 8, 0].map { shift in UInt8(truncatingIfNeeded: word >> shift) }
        }
    }

    /// Rotates a 32-bit word right by the given number of bits: ROTR, §3.2.
    private static func rotateRight(_ x: UInt32, by n: UInt32) -> UInt32 {
        (x >> n) | (x << (32 - n))
    }

    // swiftformat:disable wrap wrapArguments

    /// §4.2.2 SHA-256 constants: K, the first 32 bits of the fractional parts of the cube roots of the first 64 prime
    /// numbers.
    private static let roundConstants: [UInt32] = [
        0x428A_2F98, 0x7137_4491, 0xB5C0_FBCF, 0xE9B5_DBA5, 0x3956_C25B, 0x59F1_11F1, 0x923F_82A4, 0xAB1C_5ED5,
        0xD807_AA98, 0x1283_5B01, 0x2431_85BE, 0x550C_7DC3, 0x72BE_5D74, 0x80DE_B1FE, 0x9BDC_06A7, 0xC19B_F174,
        0xE49B_69C1, 0xEFBE_4786, 0x0FC1_9DC6, 0x240C_A1CC, 0x2DE9_2C6F, 0x4A74_84AA, 0x5CB0_A9DC, 0x76F9_88DA,
        0x983E_5152, 0xA831_C66D, 0xB003_27C8, 0xBF59_7FC7, 0xC6E0_0BF3, 0xD5A7_9147, 0x06CA_6351, 0x1429_2967,
        0x27B7_0A85, 0x2E1B_2138, 0x4D2C_6DFC, 0x5338_0D13, 0x650A_7354, 0x766A_0ABB, 0x81C2_C92E, 0x9272_2C85,
        0xA2BF_E8A1, 0xA81A_664B, 0xC24B_8B70, 0xC76C_51A3, 0xD192_E819, 0xD699_0624, 0xF40E_3585, 0x106A_A070,
        0x19A4_C116, 0x1E37_6C08, 0x2748_774C, 0x34B0_BCB5, 0x391C_0CB3, 0x4ED8_AA4A, 0x5B9C_CA4F, 0x682E_6FF3,
        0x748F_82EE, 0x78A5_636F, 0x84C8_7814, 0x8CC7_0208, 0x90BE_FFFA, 0xA450_6CEB, 0xBEF9_A3F7, 0xC671_78F2,
    ]

    /// §5.3.3 Initial hash value: H0, the first 32 bits of the fractional parts of the square roots of the first eight
    /// prime numbers.
    private static let initialHashValue: [UInt32] = [
        0x6A09_E667, 0xBB67_AE85, 0x3C6E_F372, 0xA54F_F53A, 0x510E_527F, 0x9B05_688C, 0x1F83_D9AB, 0x5BE0_CD19,
    ]

    // swiftformat:enable wrap wrapArguments
}
