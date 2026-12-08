@testable import SampleOAuthLogin
import Foundation
import Testing

// MARK: - PKCE

/// The PKCE pair, with RFC 7636's own example.
struct PKCETests {
    /// RFC 7636, Appendix B: the verifier's challenge.
    @Test func appendixB() {
        let pkce = PKCE(codeVerifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        #expect(pkce.codeChallenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        #expect(pkce.codeChallengeMethod == "S256")
    }

    /// A random verifier has 43 base64url characters, and is new each time.
    @Test func random() {
        let first = PKCE.random()
        let second = PKCE.random()
        #expect(first.codeVerifier.count == 43)
        #expect(first.codeVerifier.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" })
        #expect(first.codeVerifier != second.codeVerifier)
    }
}

// MARK: - Base64url

/// Base64url, both ways.
struct Base64URLTests {
    /// The characters that differ from Base64, and no padding.
    @Test func encode() {
        #expect(Base64URL.encode([0xFB, 0xFF]) == "-_8")
        #expect(Base64URL.encode(Array("a".utf8)) == "YQ")
    }

    /// Without padding, and with it.
    @Test func decode() {
        #expect(Base64URL.decode("-_8") == Data([0xFB, 0xFF]))
        #expect(Base64URL.decode("YQ==") == Data("a".utf8))
        #expect(Base64URL.decode("!") == nil)
    }
}

// MARK: - The authorisation request

/// The request's URL, and the reading of its answer.
struct AuthorizationRequestTests {
    /// A request with known values.
    let request = AuthorizationRequest(
        clientID: "client.apps.googleusercontent.com",
        redirectURI: URL(string: "http://127.0.0.1:49152/")!,
        state: "the-state",
        nonce: "the-nonce",
        pkce: PKCE(codeVerifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
    )

    /// The URL is Google's endpoint with every parameter.
    @Test func url() throws {
        let components = try #require(URLComponents(url: request.url, resolvingAgainstBaseURL: false))
        #expect(components.host == "accounts.google.com")
        #expect(components.path == "/o/oauth2/v2/auth")
        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(items == [
            "client_id": "client.apps.googleusercontent.com",
            "redirect_uri": "http://127.0.0.1:49152/",
            "response_type": "code",
            "scope": "openid email profile",
            "state": "the-state",
            "nonce": "the-nonce",
            "code_challenge": "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM",
            "code_challenge_method": "S256",
            "access_type": "offline",
            "prompt": "consent",
        ])
    }

    /// A redirect with the state and a code gives the code, decoded.
    @Test func code() throws {
        let redirect = URL(string: "http://127.0.0.1:49152/?state=the-state&code=4%2F0Ab&scope=email")!
        #expect(try request.code(from: redirect) == "4/0Ab")
    }

    /// Another state is refused, even with an error or a code.
    @Test func stateMismatch() {
        #expect(throws: LoginError.stateMismatch) {
            try request.code(from: URL(string: "http://127.0.0.1:49152/?state=other&code=c")!)
        }
        #expect(throws: LoginError.stateMismatch) {
            try request.code(from: URL(string: "http://127.0.0.1:49152/?code=c")!)
        }
    }

    /// Google's error, as when the user declines.
    @Test func denied() {
        #expect(throws: LoginError.authorizationFailed(error: "access_denied", description: nil)) {
            try request.code(from: URL(string: "http://127.0.0.1:49152/?state=the-state&error=access_denied")!)
        }
    }

    /// Neither a code nor an error.
    @Test func missingCode() {
        #expect(throws: LoginError.missingCode) {
            try request.code(from: URL(string: "http://127.0.0.1:49152/?state=the-state")!)
        }
    }
}

// MARK: - Tokens

/// The token endpoint's answers.
struct TokenResponseTests {
    /// The answer to a code, with a refresh token and an ID token.
    @Test func withRefreshToken() throws {
        let json = """
        {"access_token": "ya29.a", "expires_in": 3599, "refresh_token": "1//r", "scope": "openid email",
         "token_type": "Bearer", "id_token": "h.p.s"}
        """
        let tokens = try JSONDecoder().decode(TokenResponse.self, from: Data(json.utf8))
        #expect(tokens.accessToken == "ya29.a")
        #expect(tokens.expiresIn == 3599)
        #expect(tokens.refreshToken == "1//r")
        #expect(tokens.idToken == "h.p.s")
    }

    /// The answer to a refresh, without a refresh token.
    @Test func withoutRefreshToken() throws {
        let json = #"{"access_token": "ya29.b", "expires_in": 3599, "scope": "openid", "token_type": "Bearer"}"#
        let tokens = try JSONDecoder().decode(TokenResponse.self, from: Data(json.utf8))
        #expect(tokens.refreshToken == nil)
        #expect(tokens.idToken == nil)
    }
}

// MARK: - The ID token

/// Reading and checking an ID token.
struct IDTokenTests {
    /// A token of Google's for the client and the nonce, which expires at `exp`.
    static func token(aud: String = "client", nonce: String? = "n", exp: Int = 2_000_000_000) -> String {
        let header = #"{"alg":"RS256","kid":"k","typ":"JWT"}"#
        var claims: [String: Any] = [
            "iss": "https://accounts.google.com",
            "sub": "1234",
            "aud": aud,
            "exp": exp,
            "iat": exp - 3600,
            "email": "ada@example.com",
            "email_verified": true,
            "name": "Ada",
        ]
        claims["nonce"] = nonce
        let payload = try! JSONSerialization.data(withJSONObject: claims)
        return "\(Base64URL.encode(Array(header.utf8))).\(Base64URL.encode(payload)).signature"
    }

    /// The moment against which the tokens are checked, before they expire.
    let now = Date(timeIntervalSince1970: 1_900_000_000)

    /// The header, the payload and the claims.
    @Test func claims() throws {
        let idToken = try IDToken(Self.token())
        #expect(idToken.header.contains("RS256"))
        #expect(idToken.claims.sub == "1234")
        #expect(idToken.claims.email == "ada@example.com")
        #expect(idToken.claims.emailVerified == true)
        #expect(idToken.claims.name == "Ada")
        try idToken.validate(clientID: "client", nonce: "n", now: now)
    }

    /// What isn't a JWT.
    @Test func notAJWT() {
        #expect(throws: LoginError.invalidIDToken("it isn't a JSON Web Token")) {
            try IDToken("only.two")
        }
    }

    /// A token for another client.
    @Test func otherAudience() throws {
        let idToken = try IDToken(Self.token(aud: "other"))
        #expect(throws: LoginError.invalidIDToken("its audience is another client")) {
            try idToken.validate(clientID: "client", nonce: "n", now: now)
        }
    }

    /// A token for another login, or without a nonce.
    @Test func otherNonce() throws {
        for nonce in ["other", nil] {
            let idToken = try IDToken(Self.token(nonce: nonce))
            #expect(throws: LoginError.invalidIDToken("its nonce isn't the request's")) {
                try idToken.validate(clientID: "client", nonce: "n", now: now)
            }
        }
    }

    /// An expired token.
    @Test func expired() throws {
        let idToken = try IDToken(Self.token(exp: 1_800_000_000))
        #expect(throws: LoginError.invalidIDToken("it expired")) {
            try idToken.validate(clientID: "client", nonce: "n", now: now)
        }
    }
}
