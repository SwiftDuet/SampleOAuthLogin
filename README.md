# SampleOAuthLogin

SampleOAuthLogin is an application made with [SwiftDuet](https://github.com/SwiftDuet/SwiftDuet): a window with a counter whose count lives in Swift, which its page shows and changes with ▲ and ▼. Its frontend is in Preact and TypeScript, compiled with Vite from Vite's `preact-ts` template, carried in a cassette linked statically into the executable.

With its `HotReloadable` trait, it shows the frontend from Vite's development server instead, with hot module replacement: `Scripts/HotRun.py` starts both.

## Structure

```text
README.md
LICENSE
Package.swift
Distribute.yaml                  the profiles of sdbundler, for macOS, Windows and Linux
.swift-version                   the version of Swift, which swiftformat reads
.swiftformat                     swiftformat's options
Artwork/Icon/                    the application's icon, Icon.png
Distributables/                  where sdbundler puts what it makes (not committed)
Documentation/
FrontendSource/                  the frontend's project: Preact, TypeScript and Vite
Sources/SampleOAuthLogin/        the application
Sources/Frontend/                the pages that Vite compiles from FrontendSource, which sdcassette packs (not committed)
Sources/FrontendCassette/        the cassette target: the cassette and the C file that embeds it (not committed)
Sources/SDBundlerMailbox/        receives the identity that sdbundler writes in AppIdentity.swift
Tests/SampleOAuthLoginTests/
Scripts/                         see Scripts/README.md
```

Run it with `Scripts/Run.py`, and make its distributables with `Scripts/Distribute.py`: the repository doesn't have the compiled pages or the cassette, which they make. The scripts need SwiftDuet's tools, sdgen, sdcassette and sdbundler, on the `PATH`. See `Scripts/README.md`.

The organisation follows SwiftDuet's [model project organisation](https://github.com/SwiftDuet/CreateAppAssistant/blob/main/Documentation/ModelProjectOrganization.md).
