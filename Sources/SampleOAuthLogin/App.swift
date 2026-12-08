import SwiftDuet

/// The application: it opens the main window when it starts, and ends when the window closes.
@MainActor
final class AppDelegate: DesktopDelegate {
    let window = MainWindow()

    func didFinishLaunching() {
        Desktop.shared.attach(window)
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
