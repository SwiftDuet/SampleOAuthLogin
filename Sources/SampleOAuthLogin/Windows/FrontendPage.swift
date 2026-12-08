import Cassette
import Foundation
import SwiftDuet

/// The page of a window: one of the HTML files of the frontend, in the cassette Main, linked into the executable.
///
/// With the package's `HotReloadable` trait, it's the file on Vite's development server instead, which
/// `Scripts/HotRun.py` starts, and which updates the page as its files change.
///
/// - Parameter file: The HTML file, such as `user.html`, at the root of the frontend.
/// - Returns: The page.
func frontendPage(_ file: String) -> any Page {
    #if HotReloadable
        ExternalPage(url: URL(string: "http://localhost:5173/\(file)")!)
    #else
        CassettePage(embedded: "Main", index: file)
    #endif
}
