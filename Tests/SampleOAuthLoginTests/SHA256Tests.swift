#if canImport(CryptoKit)
    // The module SampleOAuthLogin holds a type of the same name, its @main entry point, so `SampleOAuthLogin.SHA256`
    // would look in that type. Importing the enum by name instead makes plain `SHA256` the app's, shadowing
    // CryptoKit's, which the tests call `CryptoKit.SHA256`.
    @testable import enum SampleOAuthLogin.SHA256
    import CryptoKit
    import Foundation
    import Testing

    /// Compares the app's SHA-256 with CryptoKit's, which only Apple's platforms have.
    struct SHA256Tests {
        /// The digest CryptoKit computes for the same message.
        private func oracle(_ message: [UInt8]) -> [UInt8] {
            Array(CryptoKit.SHA256.hash(data: message))
        }

        /// Hashes the empty message.
        @Test func emptyMessage() {
            #expect(SHA256.hash([]) == oracle([]))
        }

        /// Hashes "abc", the one-block example of FIPS 180-4.
        @Test func abc() {
            let message = Array("abc".utf8)
            #expect(SHA256.hash(message) == oracle(message))
        }

        /// Hashes the 448-bit example message, whose padding spills into a second block.
        @Test func twoBlockMessage() {
            let message = Array("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq".utf8)
            #expect(SHA256.hash(message) == oracle(message))
        }

        /// Hashes one million 'a's.
        @Test func oneMillionAs() {
            let message = [UInt8](repeating: UInt8(ascii: "a"), count: 1_000_000)
            #expect(SHA256.hash(message) == oracle(message))
        }

        /// Hashes pseudo-random messages of every length from 0 to 300 bytes, across the padding boundaries.
        @Test func everyLengthUpTo300() {
            var generator = SplitMix64(seed: 0x5EED)
            for length in 0 ... 300 {
                let message = (0 ..< length).map { _ in UInt8.random(in: .min ... .max, using: &generator) }
                #expect(SHA256.hash(message) == oracle(message), "length \(length)")
            }
        }

        /// Computes the code challenge of RFC 7636, Appendix B.
        @Test func pkceCodeChallenge() {
            let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
            let digest = SHA256.hash(Array(verifier.utf8))
            let challenge = Data(digest).base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
            #expect(digest == oracle(Array(verifier.utf8)))
            #expect(challenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        }
    }

    /// A small seeded random number generator, so that the pseudo-random messages are the same on every run.
    private struct SplitMix64: RandomNumberGenerator {
        var state: UInt64

        init(seed: UInt64) {
            state = seed
        }

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }
#endif
