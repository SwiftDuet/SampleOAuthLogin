import SwiftDuet

/// The application: one login, shown in three windows side by side.
@MainActor
final class AppDelegate: DesktopDelegate {
    /// The login, which the three windows show.
    let session = LoginSession()
    /// What the user sees: the button that logs in.
    lazy var userWindow = UserWindow(session: session)
    /// What the developer configures: the client's ID and secret.
    lazy var developerWindow = DeveloperWindow(session: session, beside: userWindow)
    /// What the application sees: the steps of the login, and the tokens.
    lazy var instanceWindow = InstanceWindow(session: session, beside: userWindow)

    func didFinishLaunching() {
        // The user's window first, in the middle of the screen: the others are placed beside it.
        Desktop.shared.attach(userWindow)
        Desktop.shared.attach(developerWindow)
        Desktop.shared.attach(instanceWindow)
    }
}

@main
struct SampleOAuthLogin {
    @MainActor
    static func main() {
        Desktop.shared.delegate = AppDelegate()
        Desktop.shared.run()
    }
}
