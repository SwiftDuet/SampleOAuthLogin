import SwiftDuet

/// The developer's window: what the application needs from the Google Cloud Console, the client's ID and secret.
@Exposed("/FrontendSource/src/bridge/DeveloperWindow.ts")
final class DeveloperWindow: Window {
    /// What the page shows.
    struct View: Codable, Equatable {
        /// The client's ID, as the developer gave it.
        let clientID: String
        /// The client's secret, as the developer gave it.
        let clientSecret: String
        /// The scopes that the login asks for.
        let scopes: [String]
        /// Whether both are given.
        let isConfigured: Bool
    }

    /// What the page shows, which changes with the session.
    @Tell var view = View(clientID: "", clientSecret: "", scopes: Google.scopes, isConfigured: false)

    /// The login.
    private let session: LoginSession

    override var page: any Page {
        frontendPage("developer.html")
    }

    /// Creates the window, beside the user's.
    init(session: LoginSession, beside userWindow: Window) {
        self.session = session
        super.init(
            title: "Developer",
            size: Size(width: 420, height: 560),
            position: .beside(userWindow, .leftTop, spacing: 16)
        )
        session.observe { [weak self] in self?.update() }
        update()
    }

    /// Sets the client's ID and secret, from the page's fields.
    @Invocable func configure(clientID: String, clientSecret: String) {
        session.configure(clientID: clientID, clientSecret: clientSecret)
    }

    /// Shows the session as it is now.
    private func update() {
        view = View(
            clientID: session.clientID,
            clientSecret: session.clientSecret,
            scopes: Google.scopes,
            isConfigured: session.isConfigured
        )
    }
}
