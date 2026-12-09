import Foundation
import LoopbackRedirect
import SwiftDuet

/// The login with Google, step by step: the one object that the three windows show.
///
/// It holds what the developer configured, the client's ID and secret, and what the application has from the login, the
/// tokens and the user, all only in memory. It runs the login of RFC 8252, *OAuth 2.0 for Native Apps*:
///
/// 1. It listens on the loopback address, 127.0.0.1, at a free port, where the browser will come back.
/// 2. It makes an authorisation request, with a fresh state, nonce and PKCE pair.
/// 3. It opens Google's sign-in page in the system's browser, where the user signs in and consents.
/// 4. It receives the browser's redirect, and reads the authorisation code from it.
/// 5. It trades the code, with the PKCE code verifier, for tokens.
/// 6. It reads the ID token and checks that it's for this login.
/// 7. It asks Google who the user is, with the access token.
///
/// Each step goes in ``steps``, with the values that the application saw, for the instance's window. The windows ask to
/// be told of every change with ``observe(_:)``.
@MainActor
final class LoginSession {
    // MARK: What the windows show

    /// Where the login is.
    enum Phase: String, Codable {
        /// No one is logged in.
        case signedOut
        /// The browser shows Google's sign-in page; the application waits for the redirect.
        case waitingForBrowser
        /// The browser came back; the application trades the code for tokens and checks them.
        case exchangingCode
        /// The user is logged in.
        case signedIn
    }

    /// The user who logged in, from the ID token's claims.
    struct User: Codable, Equatable {
        /// Their name.
        let name: String
        /// Their email address.
        let email: String
        /// The address of their picture.
        let picture: String?
    }

    /// A value that the application saw, with its technical name, such as `state` or `id_token`.
    struct Field: Codable, Equatable {
        /// The name, as OAuth or Google calls the value.
        let name: String
        /// The value; JSON is indented.
        let value: String
    }

    /// A step of the login, as the instance's window shows it.
    struct Step: Codable, Equatable {
        /// What the application did, such as “Trade the code for tokens”.
        let title: String
        /// Why, in a sentence.
        let note: String
        /// The values that it saw.
        let fields: [Field]
        /// Whether the step failed.
        let failed: Bool
    }

    /// The client's ID, from the Google Cloud Console.
    private(set) var clientID = ""
    /// The client's secret, from the Google Cloud Console.
    private(set) var clientSecret = ""
    /// Where the login is.
    private(set) var phase = Phase.signedOut
    /// The user who logged in.
    private(set) var user: User?
    /// What went wrong last, if the last action failed.
    private(set) var error: String?
    /// What the application did since the login started, in order.
    private(set) var steps: [Step] = []
    /// The latest tokens.
    private(set) var tokens: TokenResponse?
    /// The refresh token, which only the first token response carries.
    private(set) var refreshToken: String?

    /// Whether the developer gave the client's ID and secret, without which there's no login.
    var isConfigured: Bool {
        !clientID.isEmpty && !clientSecret.isEmpty
    }

    /// The task of the login or of the action under way, which ``cancel()`` cancels.
    private var task: Task<Void, Never>?
    /// What to call on every change.
    private var observers: [() -> Void] = []

    /// Calls a closure on every change, from now on: how a window keeps its page up to date.
    ///
    /// - Parameter observer: The closure, which reads what it shows from the session.
    func observe(_ observer: @escaping () -> Void) {
        observers.append(observer)
    }

    // MARK: The developer's window

    /// Sets the client's ID and secret, which the next login uses.
    ///
    /// - Parameters:
    ///   - clientID: The client's ID, such as `1234-abcd.apps.googleusercontent.com`.
    ///   - clientSecret: The client's secret, such as `GOCSPX-…`.
    func configure(clientID: String, clientSecret: String) {
        self.clientID = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.clientSecret = clientSecret.trimmingCharacters(in: .whitespacesAndNewlines)
        changed()
    }

    // MARK: The user's window

    /// Starts a login in the browser.
    func logIn() {
        guard isConfigured, phase == .signedOut else {
            return
        }
        steps = []
        run { try await self.login() }
    }

    /// Stops waiting for the browser, or whatever the application is doing.
    func cancel() {
        task?.cancel()
    }

    /// Logs the user out: gives the token back to Google, and forgets the tokens and the user.
    func logOut() {
        guard phase == .signedIn, let token = refreshToken ?? tokens?.accessToken else {
            return
        }
        run {
            // Revoking the refresh token revokes the access tokens made with it too.
            try await GoogleClient.revoke(token)
            self.record(
                "Revoke the token",
                note: "Google invalidates it, so it can't be used even if it was copied.",
                fields: [Field(name: "token", value: token)]
            )
            self.forget()
        }
    }

    // MARK: The instance's window

    /// Gets a new access token with the refresh token, without the browser.
    func refresh() {
        guard phase == .signedIn, let refreshToken else {
            return
        }
        run {
            let (tokens, json) = try await GoogleClient.refresh(
                refreshToken,
                clientID: self.clientID,
                clientSecret: self.clientSecret
            )
            self.tokens = tokens
            self.record(
                "Refresh the access token",
                note: "The refresh token gets a new access token, without the browser.",
                fields: [
                    Field(name: "POST", value: Google.tokenEndpoint.absoluteString),
                    Field(name: "response", value: json),
                ]
            )
        }
    }

    /// Asks Google who the user is, with the current access token.
    func callUserInfo() {
        guard phase == .signedIn, let accessToken = tokens?.accessToken else {
            return
        }
        run { try await self.askUserInfo(accessToken: accessToken) }
    }

    // MARK: The login

    /// The login, from listening on the loopback address to knowing who the user is.
    private func login() async throws {
        // 1. Listen on 127.0.0.1, at a port that the system chooses, before anything else: the redirect URI that Google
        // needs has the port.
        let listener = try LoopbackRedirectListener()
        record(
            "Listen on the loopback address",
            note: "The browser will come back here. Only this computer can connect to 127.0.0.1.",
            fields: [Field(name: "redirect_uri", value: listener.redirectURI.absoluteString)]
        )

        // 2. Make the authorisation request, with fresh random values for this login only.
        let request = AuthorizationRequest(clientID: clientID, redirectURI: listener.redirectURI)
        record(
            "Make the authorization request",
            note: "The state, the nonce and the PKCE pair tie the answer, the ID token and the token request to it.",
            fields: [
                Field(name: "state", value: request.state),
                Field(name: "nonce", value: request.nonce),
                Field(name: "code_verifier", value: request.pkce.codeVerifier),
                Field(name: "code_challenge", value: request.pkce.codeChallenge),
                Field(name: "code_challenge_method", value: request.pkce.codeChallengeMethod),
            ]
        )

        // 3. Open Google's sign-in page in the system's browser, where the user signs in and consents. The application
        // never sees the password.
        phase = .waitingForBrowser
        Desktop.shared.openExternally(request.url)
        record(
            "Open the browser",
            note: "The user signs in at Google, in the browser that already knows them, and consents.",
            fields: [Field(name: "url", value: request.url.absoluteString)]
        )

        // 4. Wait for the browser to come back to the redirect URI, for up to five minutes, and read the code.
        let redirect = try await listener.waitForRedirect(respondingWith: Self.browserPage, timeout: .seconds(300))
        let code = try request.code(from: redirect)
        phase = .exchangingCode
        record(
            "Receive the redirect",
            note: "The state is the request's, so the answer is to this login.",
            fields: [Field(name: "redirect", value: redirect.absoluteString), Field(name: "code", value: code)]
        )

        // 5. Trade the code for tokens, proving with the code verifier that this is the application that asked.
        let (tokens, json) = try await GoogleClient.exchange(code: code, of: request, clientSecret: clientSecret)
        self.tokens = tokens
        refreshToken = tokens.refreshToken
        record(
            "Trade the code for tokens",
            note: "A POST straight to Google, with the code verifier and the client's secret.",
            fields: [
                Field(name: "POST", value: Google.tokenEndpoint.absoluteString),
                Field(name: "response", value: json),
            ]
        )

        // 6. Read the ID token, and check that Google issued it, for this application, for this login, and that it
        // hasn't expired.
        guard let token = tokens.idToken else {
            throw LoginError.invalidIDToken("the token response has none")
        }
        let idToken = try IDToken(token)
        try idToken.validate(clientID: clientID, nonce: request.nonce)
        record(
            "Check the ID token",
            note: "iss, aud, exp and nonce are as expected. It came straight from Google over TLS, so its signature needn't be checked.",
            fields: [Field(name: "header", value: idToken.header), Field(name: "payload", value: idToken.payload)]
        )

        // 7. Ask Google who the user is, with the access token, as any request to an API on their behalf.
        try await askUserInfo(accessToken: tokens.accessToken)
        user = User(
            name: idToken.claims.name ?? idToken.claims.sub,
            email: idToken.claims.email ?? "",
            picture: idToken.claims.picture
        )
        phase = .signedIn
    }

    /// Asks Google who the user is, and records the answer.
    private func askUserInfo(accessToken: String) async throws {
        let json = try await GoogleClient.userInfo(accessToken: accessToken)
        record(
            "Ask who the user is",
            note: "A GET with the access token as a bearer token, as any call to an API on the user's behalf.",
            fields: [
                Field(name: "GET", value: Google.userInfoEndpoint.absoluteString),
                Field(name: "response", value: json),
            ]
        )
    }

    // MARK: Running and recording

    /// Runs an action as the task under way, recording its failure, or its cancellation, as a step.
    private func run(_ action: @escaping () async throws -> Void) {
        error = nil
        task = Task {
            do {
                try await action()
            }
            catch is CancellationError {
                record("Cancel", note: "The application stopped waiting.", fields: [], failed: true)
                if phase != .signedIn {
                    forget()
                }
            }
            catch {
                self.error = error.localizedDescription
                record("Fail", note: error.localizedDescription, fields: [], failed: true)
                if phase != .signedIn {
                    forget()
                }
            }
            task = nil
            changed()
        }
    }

    /// Adds a step, and tells the windows.
    private func record(_ title: String, note: String, fields: [Field], failed: Bool = false) {
        steps.append(Step(title: title, note: note, fields: fields, failed: failed))
        changed()
    }

    /// Forgets the tokens and the user.
    private func forget() {
        tokens = nil
        refreshToken = nil
        user = nil
        phase = .signedOut
        changed()
    }

    /// Tells the windows that something changed.
    private func changed() {
        for observer in observers {
            observer()
        }
    }

    /// The page that the browser's tab shows once the application has the redirect.
    private static let browserPage = """
    <!DOCTYPE html>
    <html lang="en">
    <meta charset="utf-8">
    <meta name="color-scheme" content="light dark">
    <title>SampleOAuthLogin</title>
    <body style="font: 15px/1.5 system-ui, sans-serif; display: grid; place-items: center; height: 90vh; margin: 0">
    <p>SampleOAuthLogin has the answer. You can close this tab.</p>
    </body>
    </html>
    """
}
