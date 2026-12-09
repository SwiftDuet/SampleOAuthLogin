import Foundation

/// The request that sends the user to Google, in the browser, to sign in and consent; and the reading of its answer.
///
/// A request is made for one login, with fresh random values: the `state`, which ties the answer to the request; the
/// `nonce`, which ties the ID token to it; and the PKCE pair, which ties the token request to it. The application keeps
/// the request until the browser comes back.
///
/// ```swift
/// let request = AuthorizationRequest(clientID: clientID, redirectURI: listener.redirectURI)
/// Desktop.shared.openExternally(request.url)
/// let redirect = try await listener.waitForRedirect(respondingWith: page, timeout: .seconds(300))
/// let code = try request.code(from: redirect)
/// ```
///
/// See Google's [OAuth 2.0 for iOS & Desktop Apps](https://developers.google.com/identity/protocols/oauth2/native-app).
struct AuthorizationRequest {
    /// The client's ID, from the Google Cloud Console.
    let clientID: String
    /// Where the browser comes back: the loopback listener's address.
    let redirectURI: URL
    /// A random value that the answer must carry back unchanged, against forged answers (RFC 6749, §10.12).
    let state: String
    /// A random value that the ID token must carry, against replayed tokens (OpenID Connect Core, §3.1.2.1).
    let nonce: String
    /// The code verifier, which the application keeps, and the challenge, which the request carries.
    let pkce: PKCE

    /// Makes a request for one login, with fresh random values unless they're given.
    ///
    /// - Parameters:
    ///   - clientID: The client's ID.
    ///   - redirectURI: Where the browser comes back.
    ///   - state: The state; random by default.
    ///   - nonce: The nonce; random by default.
    ///   - pkce: The PKCE pair; random by default.
    init(
        clientID: String,
        redirectURI: URL,
        state: String = Base64URL.random(),
        nonce: String = Base64URL.random(),
        pkce: PKCE = .random()
    ) {
        self.clientID = clientID
        self.redirectURI = redirectURI
        self.state = state
        self.nonce = nonce
        self.pkce = pkce
    }

    /// The address of Google's sign-in page for this request, which the application opens in the browser.
    var url: URL {
        var components = URLComponents(url: Google.authorizationEndpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            // Who asks: the client of the Google Cloud Console.
            URLQueryItem(name: "client_id", value: clientID),
            // Where the browser comes back with the answer.
            URLQueryItem(name: "redirect_uri", value: redirectURI.absoluteString),
            // What the answer is: an authorisation code, to trade for tokens.
            URLQueryItem(name: "response_type", value: "code"),
            // What the application asks to know.
            URLQueryItem(name: "scope", value: Google.scopes.joined(separator: " ")),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "nonce", value: nonce),
            URLQueryItem(name: "code_challenge", value: pkce.codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: pkce.codeChallengeMethod),
            // A refresh token too, to get new access tokens without the browser. Google gives it only when the user
            // consents, so the consent is asked every time.
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent"),
        ]
        return components.url!
    }

    /// Reads the answer that the browser brought back to the redirect URI, and returns its authorisation code.
    ///
    /// - Parameter redirect: The URL that the browser asked for, whose query holds the answer.
    /// - Returns: The authorisation code, to trade for tokens.
    /// - Throws: ``LoginError/stateMismatch`` if the answer isn't to this request,
    ///   ``LoginError/authorizationFailed(error:description:)`` if Google refused, as when the user declined, and
    ///   ``LoginError/missingCode`` if the answer has no code.
    func code(from redirect: URL) throws(LoginError) -> String {
        let items = URLComponents(url: redirect, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value
        }

        // 1. The state must be the one sent; otherwise the answer may be to someone else's request.
        guard value("state") == state else {
            throw .stateMismatch
        }
        // 2. An error, such as access_denied when the user declined.
        if let error = value("error") {
            throw .authorizationFailed(error: error, description: value("error_description"))
        }
        // 3. The code.
        guard let code = value("code"), !code.isEmpty else {
            throw .missingCode
        }
        return code
    }
}
