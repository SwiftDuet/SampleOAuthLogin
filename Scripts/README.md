# Scripts

The scripts need `sdgen`, `sdcassette`, `sdbundler`, Node.js with `npm` and Python 3. Run them from anywhere: they work from the project's root. SwiftDuet's tools must be on the `PATH`.

| Script | What it does and when to use it |
|---|---|
| `BuildFrontend.py` | Compiles the frontend: generates the TypeScript of the window with `sdgen`, installs the dependencies if they're missing, and builds the pages with Vite from `FrontendSource` into `Sources/Frontend`. Use it after changing the frontend. |
| `HotRunFrontend.py` | Runs Vite's development server, with hot module replacement, and opens the page in the browser. Use it to work on the frontend alone. |
| `HotRun.py` | Runs Vite's development server and the application, built with its `HotReloadable` trait, which shows the page from that server. Use it to work on the frontend and the application together. |
| `SDGenWatch.py` | Runs `sdgen` with its watch option, which generates the TypeScript of the window again whenever its Swift declarations change. Leave it running while you edit them. |
| `Run.py` | Compiles the frontend with `BuildFrontend.py`, packs it into the cassette, and runs the debug build, which has no bundle. Use it to try the application. |
| `Distribute.py [profile]` | Does what `Run.py` does before running, and then runs `sdbundler` on this project, into `Distributables`. Without a profile, it asks which one to use, among those of `Distribute.yaml` that this machine can build, because Swift doesn't cross-compile. |
| `Format.py` | Formats the Swift sources with `swiftformat`, as `.swiftformat` says. |
