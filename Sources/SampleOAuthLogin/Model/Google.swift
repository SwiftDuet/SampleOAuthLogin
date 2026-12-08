import Foundation

/// The addresses and values of Google's OAuth 2.0 and OpenID Connect services that the login uses.
///
/// They come from Google's discovery document, https://accounts.google.com/.well-known/openid-configuration, which an
/// application could also read when it starts. They're written here so the example reads from top to bottom.
enum Google {
    /// Where the browser goes to sign the user in and ask for their consent.
    static let authorizationEndpoint = URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!

    /// Where the application trades the authorisation code, or a refresh token, for tokens.
    static let tokenEndpoint = URL(string: "https://oauth2.googleapis.com/token")!

    /// Where the application asks, with the access token, who the user is.
    static let userInfoEndpoint = URL(string: "https://openidconnect.googleapis.com/v1/userinfo")!

    /// Where the application gives a token back when the user logs out.
    static let revocationEndpoint = URL(string: "https://oauth2.googleapis.com/revoke")!

    /// The values that an ID token from Google has as its issuer, `iss`.
    static let issuers: Set<String> = ["https://accounts.google.com", "accounts.google.com"]

    /// What the application asks to know of the user: who they are (`openid`), their email address and their profile,
    /// their name and picture.
    static let scopes = ["openid", "email", "profile"]
}
