# Scripts

The scripts need Node.js with `npm` and Python 3. Run them from anywhere: they work from the project's root.

SwiftDuet's tool, `sd-cli`, doesn't need installing: the scripts run it with `swift run sd-cli`, which is always the version of SwiftDuet that the package uses. SwiftPM builds it the first time, and again when SwiftDuet is updated.

| Script | What it does and when to use it |
|---|---|
| `BuildFrontend.py` | Compiles the frontend: generates the TypeScript of the windows with `sd-cli generate`, installs the dependencies if they're missing, and builds the pages with Vite from `FrontendSource` into `Sources/Frontend`. Use it after changing the frontend. |
| `HotRunFrontend.py` | Runs Vite's development server, with hot module replacement, and opens the user's page in the browser. Use it to work on the frontend alone. |
| `HotRun.py` | Runs Vite's development server and the application, built with its `HotReloadable` trait, which shows the pages from that server. Use it to work on the frontend and the application together. |
| `Gen.py` | Runs `sd-cli generate` once, which generates the TypeScript of the windows from their Swift declarations, into `FrontendSource/src/bridge`. |
| `HotGen.py` | Runs `sd-cli generate` with its watch option, which generates the TypeScript of the windows again whenever their Swift declarations change. Leave it running while you edit them. |
| `Run.py` | Compiles the frontend with `BuildFrontend.py`, packs it into the cassette, and runs the debug build, which has no bundle. Use it to try the application. |
| `Distribute.py [profile]` | Does what `Run.py` does before running, and then runs `sd-cli bundle` on this project, into `Distributables`. Without a profile, it asks which one to use, among those of `Distribute.yaml` that this machine can build, because Swift doesn't cross-compile. |
| `Format.py` | Formats the Swift sources with `swiftformat`, as `.swiftformat` says. |
