import Foundation

/// An ID token: the JSON Web Token (RFC 7519) with which Google says who signed in, to which application, and when.
///
/// A JWT is three base64url parts separated by dots: a header, which says how it's signed; a payload, whose fields are
/// the claims; and the signature.
///
/// The token is checked as OpenID Connect Core, §3.1.3.7, asks, except for its signature: it comes straight from
/// Google's token endpoint, over TLS, which §3.1.3.7 accepts in its place. A token that the application receives any
/// other way, such as from another program, must have its signature checked with Google's keys,
/// https://www.googleapis.com/oauth2/v3/certs.
struct IDToken {
    /// The claims of an ID token from Google that the application reads.
    struct Claims: Codable, Equatable {
        /// Who issued it: Google.
        let iss: String
        /// The user's identifier at Google, which never changes: the one to keep in an application's database.
        let sub: String
        /// For whom it was issued: the client's ID.
        let aud: String
        /// When it expires, in seconds since 1970.
        let exp: Int
        /// When it was issued, in seconds since 1970.
        let iat: Int
        /// The authorisation request's nonce.
        let nonce: String?
        /// The user's email address, with the `email` scope.
        let email: String?
        /// Whether Google verified the email address.
        let emailVerified: Bool?
        /// The user's name, with the `profile` scope.
        let name: String?
        /// The address of the user's picture, with the `profile` scope.
        let picture: String?

        /// The JSON's names.
        enum CodingKeys: String, CodingKey {
            case iss
            case sub
            case aud
            case exp
            case iat
            case nonce
            case email
            case name
            case picture
            case emailVerified = "email_verified"
        }
    }

    /// The header, as JSON.
    let header: String
    /// The payload, as JSON.
    let payload: String
    /// The payload's claims.
    let claims: Claims

    /// Reads an ID token, without checking it.
    ///
    /// - Parameter token: The token, as the token response has it.
    /// - Throws: ``LoginError/invalidIDToken(_:)`` if it isn't a JWT with the claims of Google's.
    init(_ token: String) throws(LoginError) {
        // 1. Three parts separated by dots.
        let parts = token.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, let header = Base64URL.decode(parts[0]), let payload = Base64URL.decode(parts[1]) else {
            throw .invalidIDToken("it isn't a JSON Web Token")
        }
        // 2. The payload's claims.
        do {
            claims = try JSONDecoder().decode(Claims.self, from: payload)
        }
        catch {
            throw .invalidIDToken("its claims can't be read")
        }
        self.header = String(decoding: header, as: UTF8.self)
        self.payload = String(decoding: payload, as: UTF8.self)
    }

    /// Checks that the token is for this login, as OpenID Connect Core, §3.1.3.7, asks.
    ///
    /// - Parameters:
    ///   - clientID: The client's ID, which must be the audience.
    ///   - nonce: The authorisation request's nonce, which the token must carry.
    ///   - now: The time against which to check the expiry.
    /// - Throws: ``LoginError/invalidIDToken(_:)`` with the first check that fails.
    func validate(clientID: String, nonce: String, now: Date = Date()) throws(LoginError) {
        // 1. Issued by Google.
        guard Google.issuers.contains(claims.iss) else {
            throw .invalidIDToken("its issuer is \(claims.iss)")
        }
        // 2. Issued for this application.
        guard claims.aud == clientID else {
            throw .invalidIDToken("its audience is another client")
        }
        // 3. Not expired.
        guard Double(claims.exp) > now.timeIntervalSince1970 else {
            throw .invalidIDToken("it expired")
        }
        // 4. Issued for this login.
        guard claims.nonce == nonce else {
            throw .invalidIDToken("its nonce isn't the request's")
        }
    }
}
