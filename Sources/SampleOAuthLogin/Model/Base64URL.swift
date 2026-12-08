import Foundation

/// Base64url, the variant of Base64 that OAuth and JSON Web Tokens use (RFC 4648, §5): `-` and `_` in place of `+` and
/// `/`, so that it can go in a URL as it is, and without the `=` padding.
enum Base64URL {
    /// Encodes bytes in base64url, without padding.
    ///
    /// - Parameter bytes: The bytes to encode.
    /// - Returns: The text, made of `A`–`Z`, `a`–`z`, `0`–`9`, `-` and `_`.
    static func encode(_ bytes: some Sequence<UInt8>) -> String {
        Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Decodes base64url, with or without padding.
    ///
    /// - Parameter text: The text to decode.
    /// - Returns: The bytes, or `nil` if the text isn't base64url.
    static func decode(_ text: some StringProtocol) -> Data? {
        var base64 = text
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        // Base64 comes in groups of 4 characters; the padding that base64url leaves out completes the last one.
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        return Data(base64Encoded: base64)
    }

    /// A random value, as unguessable as the system can make it, encoded in base64url.
    ///
    /// The bytes come from `SystemRandomNumberGenerator`, the system's cryptographically secure generator on every
    /// platform. 32 bytes, 256 bits, make 43 characters.
    ///
    /// - Parameter byteCount: How many random bytes to encode.
    /// - Returns: The encoded bytes.
    static func random(byteCount: Int = 32) -> String {
        encode((0 ..< byteCount).map { _ in UInt8.random(in: .min ... .max) })
    }
}
