import SwiftDuet

/// The instance's window: what the application itself sees during the login, step by step, and the tokens it has.
@Exposed("/FrontendSource/src/bridge/InstanceWindow.ts")
final class InstanceWindow: Window {
    /// What the page shows.
    struct View: Codable, Equatable {
        /// Where the login is.
        let phase: LoginSession.Phase
        /// What the application did, in order.
        let steps: [LoginSession.Step]
        /// Whether it has a refresh token, with which to get a new access token.
        let hasRefreshToken: Bool
    }

    /// What the page shows, which changes with the session.
    @Tell var view = View(phase: .signedOut, steps: [], hasRefreshToken: false)

    /// The login.
    private let session: LoginSession

    override var page: any Page {
        frontendPage("instance.html")
    }

    /// Creates the window, beside the user's.
    init(session: LoginSession, beside userWindow: Window) {
        self.session = session
        super.init(
            title: "Instance",
            size: Size(width: 560, height: 560),
            position: .beside(userWindow, .rightTop, spacing: 16)
        )
        session.observe { [weak self] in self?.update() }
        update()
    }

    /// Gets a new access token with the refresh token.
    @Invocable func refresh() {
        session.refresh()
    }

    /// Asks Google who the user is, with the access token.
    @Invocable func callUserInfo() {
        session.callUserInfo()
    }

    /// Copies a value to the clipboard, which the page asks Swift to do, since each webview has its own rules for
    /// `navigator.clipboard`.
    @Invocable func copy(_ text: String) {
        Clipboard.shared.setText(text)
    }

    /// Shows the session as it is now.
    private func update() {
        view = View(phase: session.phase, steps: session.steps, hasRefreshToken: session.refreshToken != nil)
    }
}
