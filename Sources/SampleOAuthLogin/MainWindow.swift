import Cassette
import Foundation
import SwiftDuet

/// Controller of the main window, which shows a counter. The count lives here, in Swift: the page shows it, and
/// asks to change it with its ▲ and ▼ buttons.
@Exposed("/FrontendSource/src/bridge/MainWindow.ts")
final class MainWindow: Window {
    /// The count, which the page shows.
    @Tell var count = 0

    private var counter = Counter()

    /// The window's page: index.html of the cassette Main, linked into the executable.
    ///
    /// With the package's `HotReloadable` trait, it's Vite's development server instead, which
    /// `Scripts/HotRun.py` starts, and which updates the page as its files change.
    override var page: any Page {
        #if HotReloadable
            ExternalPage(url: URL(string: "http://localhost:5173/")!)
        #else
            CassettePage(embedded: "Main")
        #endif
    }

    init() {
        super.init(title: "SampleOAuthLogin", size: Size(width: 480, height: 320))
    }

    /// Counts one up.
    @Invocable func up() {
        counter.up()
        count = counter.value
    }

    /// Counts one down.
    @Invocable func down() {
        counter.down()
        count = counter.value
    }
}
