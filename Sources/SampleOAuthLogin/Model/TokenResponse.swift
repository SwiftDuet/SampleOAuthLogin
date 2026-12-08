/// The tokens that Google gives for an authorisation code or a refresh token, as its token endpoint answers them.
///
/// The names are those of the JSON (RFC 6749, §5.1, and OpenID Connect Core, §3.1.3.3).
struct TokenResponse: Codable, Equatable {
    /// The token that the application sends, as `Authorization: Bearer …`, to Google's APIs on the user's behalf.
    let accessToken: String
    /// How many seconds the access token lasts from now, usually 3599.
    let expiresIn: Int
    /// The token with which the application gets new access tokens without the browser. Google gives it with
    /// `access_type=offline`, and not when the application refreshes.
    let refreshToken: String?
    /// The scopes that the user granted, separated by spaces.
    let scope: String
    /// How the access token is sent: `Bearer`.
    let tokenType: String
    /// The ID token, a JSON Web Token that says who the user is, with the `openid` scope.
    let idToken: String?

    /// The JSON's names.
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case expiresIn = "expires_in"
        case refreshToken = "refresh_token"
        case scope
        case tokenType = "token_type"
        case idToken = "id_token"
    }
}
