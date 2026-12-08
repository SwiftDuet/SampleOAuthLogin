/// A pair of values of Proof Key for Code Exchange (PKCE, RFC 7636), which proves that the application that trades the
/// authorisation code for tokens is the one that asked for it.
///
/// The application makes a random secret, the code verifier, for each login, and keeps it. It sends only its hash, the
/// code challenge, with the authorisation request, which goes through the browser where others could see it. When it
/// trades the code for tokens, it sends the verifier itself, straight to the provider, which checks that its hash is
/// the challenge it got. Anyone who intercepts the code in the browser can't use it without the verifier.
///
/// ```swift
/// let pkce = PKCE.random()
/// // The authorisation request carries pkce.codeChallenge and pkce.codeChallengeMethod.
/// // The token request carries pkce.codeVerifier.
/// ```
struct PKCE: Equatable {
    /// The secret that the application keeps until it trades the code: 43 to 128 characters of `A`–`Z`, `a`–`z`,
    /// `0`–`9`, `-`, `.`, `_` and `~` (RFC 7636, §4.1).
    let codeVerifier: String

    /// The hash of the code verifier that the authorisation request carries: `BASE64URL(SHA256(code_verifier))` (RFC
    /// 7636, §4.2).
    let codeChallenge: String

    /// How the challenge is made from the verifier: `S256`, SHA-256. The other method, `plain`, sends the verifier
    /// itself, and is only for applications that can't hash.
    let codeChallengeMethod = "S256"

    /// Makes the pair from a given verifier.
    ///
    /// - Parameter codeVerifier: The verifier, such as the one of RFC 7636's example.
    init(codeVerifier: String) {
        self.codeVerifier = codeVerifier
        // The challenge is the SHA-256 hash of the verifier's ASCII bytes, in base64url.
        codeChallenge = Base64URL.encode(SHA256.hash(codeVerifier.utf8))
    }

    /// Makes a pair with a new random verifier, for one login.
    ///
    /// - Returns: The pair, whose verifier is 32 random bytes in base64url, 43 characters, as RFC 7636 recommends.
    static func random() -> PKCE {
        PKCE(codeVerifier: Base64URL.random(byteCount: 32))
    }
}
