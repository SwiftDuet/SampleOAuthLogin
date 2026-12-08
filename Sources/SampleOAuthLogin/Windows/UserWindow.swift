import SwiftDuet

/// The user's window: what the user of the application sees, the button that logs in, and who is logged in.
@Exposed("/FrontendSource/src/bridge/UserWindow.ts")
final class UserWindow: Window {
    /// What the page shows.
    struct View: Codable, Equatable {
        /// Where the login is.
        let phase: LoginSession.Phase
        /// Whether the developer gave the client's ID and secret.
        let isConfigured: Bool
        /// Who is logged in.
        let user: LoginSession.User?
        /// What went wrong last.
        let error: String?
    }

    /// What the page shows, which changes with the session.
    @Tell var view = View(phase: .signedOut, isConfigured: false, user: nil, error: nil)

    /// The login.
    private let session: LoginSession

    override var page: any Page {
        frontendPage("user.html")
    }

    /// Creates the window, in the middle of the screen.
    init(session: LoginSession) {
        self.session = session
        super.init(title: "SampleOAuthLogin", size: Size(width: 360, height: 560), position: .center)
        session.observe { [weak self] in self?.update() }
        update()
    }

    /// Starts a login in the browser.
    @Invocable func logIn() {
        session.logIn()
    }

    /// Stops waiting for the browser.
    @Invocable func cancel() {
        session.cancel()
    }

    /// Logs the user out.
    @Invocable func logOut() {
        session.logOut()
    }

    /// Shows the session as it is now.
    private func update() {
        view = View(phase: session.phase, isConfigured: session.isConfigured, user: session.user, error: session.error)
    }
}
