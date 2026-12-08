import Foundation
#if canImport(FoundationNetworking)
    // On Linux and Windows, URLSession is in FoundationNetworking.
    import FoundationNetworking
#endif

/// The requests that the application makes to Google itself, outside the browser: trading the code for tokens,
/// refreshing the access token, asking who the user is, and giving a token back.
///
/// Each returns the JSON that Google answered too, so that the instance's window can show it as it came.
enum GoogleClient {
    /// Trades an authorisation code for tokens (RFC 6749, §4.1.3, with RFC 7636's `code_verifier`).
    ///
    /// - Parameters:
    ///   - code: The authorisation code that the redirect brought.
    ///   - request: The authorisation request that the code answers, whose redirect URI and code verifier the token
    /// request repeats.
    ///   - clientSecret: The client's secret, from the Google Cloud Console.
    /// - Returns: The tokens, and the JSON in which they came.
    /// - Throws: ``LoginError/requestFailed(endpoint:status:body:)`` if Google refuses, or URLSession's error.
    static func exchange(
        code: String,
        of request: AuthorizationRequest,
        clientSecret: String
    ) async throws -> (TokenResponse, json: String) {
        let data = try await post(to: Google.tokenEndpoint, form: [
            ("grant_type", "authorization_code"),
            ("code", code),
            // The same redirect URI as the authorisation request's, which Google compares.
            ("redirect_uri", request.redirectURI.absoluteString),
            // The verifier whose hash the authorisation request carried: the proof that this is the same application.
            ("code_verifier", request.pkce.codeVerifier),
            ("client_id", request.clientID),
            // Google asks desktop applications for their secret too, although it can't stay secret in an application
            // that users download; PKCE is what protects the code.
            ("client_secret", clientSecret),
        ])
        return try (JSONDecoder().decode(TokenResponse.self, from: data), prettyJSON(data))
    }

    /// Gets a new access token with the refresh token, without the browser (RFC 6749, §6).
    ///
    /// - Parameters:
    ///   - refreshToken: The refresh token of an earlier token response.
    ///   - clientID: The client's ID.
    ///   - clientSecret: The client's secret.
    /// - Returns: The new tokens, without a refresh token, and the JSON in which they came.
    /// - Throws: ``LoginError/requestFailed(endpoint:status:body:)`` if Google refuses, or URLSession's error.
    static func refresh(
        _ refreshToken: String,
        clientID: String,
        clientSecret: String
    ) async throws -> (TokenResponse, json: String) {
        let data = try await post(to: Google.tokenEndpoint, form: [
            ("grant_type", "refresh_token"),
            ("refresh_token", refreshToken),
            ("client_id", clientID),
            ("client_secret", clientSecret),
        ])
        return try (JSONDecoder().decode(TokenResponse.self, from: data), prettyJSON(data))
    }

    /// Asks Google who the user is, with the access token: a request to an API on the user's behalf.
    ///
    /// - Parameter accessToken: The access token.
    /// - Returns: The JSON of the user's information, such as `sub`, `email`, `name` and `picture`.
    /// - Throws: ``LoginError/requestFailed(endpoint:status:body:)`` if Google refuses, as when the token expired, or
    /// URLSession's error.
    static func userInfo(accessToken: String) async throws -> String {
        var request = URLRequest(url: Google.userInfoEndpoint)
        // The access token goes in the Authorization header, as a bearer token (RFC 6750, §2.1).
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        return try await prettyJSON(send(request))
    }

    /// Gives a token back to Google, which invalidates it, and, for a refresh token, the access tokens made with it
    /// (RFC 7009).
    ///
    /// - Parameter token: The refresh token, or the access token.
    /// - Throws: ``LoginError/requestFailed(endpoint:status:body:)`` if Google refuses, or URLSession's error.
    static func revoke(_ token: String) async throws {
        _ = try await post(to: Google.revocationEndpoint, form: [("token", token)])
    }

    // MARK: HTTP

    /// Sends a form, `application/x-www-form-urlencoded`, in a POST.
    ///
    /// - Returns: The body of the answer.
    private static func post(to url: URL, form: [(String, String)]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(form.map { "\(encode($0))=\(encode($1))" }.joined(separator: "&").utf8)
        return try await send(request)
    }

    /// Sends a request, and returns the body of the answer if its status is 200.
    private static func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            throw LoginError.requestFailed(
                endpoint: request.url?.absoluteString ?? "",
                status: status,
                body: String(decoding: data, as: UTF8.self)
            )
        }
        return data
    }

    /// Percent-encodes a form's name or value, leaving only the characters that never need it.
    private static func encode(_ text: String) -> String {
        let unreserved =
            CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? text
    }

    /// The JSON indented and with its keys sorted, to show; or the text as it is, if it isn't JSON.
    static func prettyJSON(_ data: Data) -> String {
        guard let object = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(
                  withJSONObject: object,
                  options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
              ) else {
            return .init(decoding: data, as: UTF8.self)
        }
        return .init(decoding: pretty, as: UTF8.self)
    }
}
