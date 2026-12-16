# SampleOAuthLogin

SampleOAuthLogin is an application made with [SwiftDuet](https://github.com/SwiftDuet/SwiftDuet) that shows how a desktop application logs a user in with Google: OAuth 2.0 with PKCE, in the system's browser, with the redirect received on the loopback address, as [RFC 8252](https://www.rfc-editor.org/rfc/rfc8252), *OAuth 2.0 for Native Apps*, and [Google](https://developers.google.com/identity/protocols/oauth2/native-app) ask.

It opens three windows side by side:

- **Developer**: what the application needs from the Google Cloud Console, the client's ID and secret.
- **User**: what the user of the application sees, the button that logs in, and who is logged in.
- **Instance**: what the application itself sees, step by step, from the authorisation request to the tokens, the claims of the ID token and the user's information, and the requests it makes with them.

Everything stays in memory: nothing is saved when the application quits.

## The login

`Sources/SampleOAuthLogin/LoginSession.swift` runs it, with a comment at every step:

1. It listens on `127.0.0.1`, at a port that the system chooses, with SwiftDuet's `LoopbackRedirectListener`.
2. It makes an authorisation request, with a fresh `state`, `nonce` and PKCE pair (`Model/AuthorizationRequest.swift`, `Model/PKCE.swift`).
3. It opens Google's sign-in page in the browser with `Desktop.shared.openExternally(_:)`.
4. It receives the browser's redirect, and reads the code from it, checking the `state`.
5. It trades the code, with the PKCE code verifier, for tokens (`Model/GoogleClient.swift`).
6. It reads the ID token and checks its issuer, audience, expiry and nonce (`Model/IDToken.swift`).
7. It asks Google who the user is, with the access token.

The PKCE challenge needs SHA-256, which `Model/SHA256.swift` computes with the standard library alone, so that the application needs no cryptography library on Windows and Linux.

## Configuring Google

1. In the [Google Auth Platform](https://console.cloud.google.com/auth/clients) of a Google Cloud project, create a client of type **Desktop app**. It needs no redirect URI: Google accepts any port on `127.0.0.1`.
2. While the app is in testing, add the accounts that will log in under **Audience › Test users**.
3. Run the application, and paste the client's ID and secret in the Developer window.

## Structure

```text
README.md
LICENSE
Package.swift
Distribute.yaml                  the profiles of sd-cli bundle, for macOS, Windows and Linux
.swift-version                   the version of Swift, which swiftformat reads
.swiftformat                     swiftformat's options
.github/workflows/               the distributables, made on every push, and published in the release of a tag
Artwork/Icon/                    the application's icon, Icon.png
Distributables/                  where sd-cli bundle puts what it makes (not committed)
Documentation/
FrontendSource/                  the frontend's project: Preact, TypeScript and Vite, with a page for each window
Sources/SampleOAuthLogin/        the application: the login, the windows, and the OAuth model in Model/
Sources/Frontend/                the pages that Vite compiles from FrontendSource, which sd-cli cassette pack packs (not committed)
Sources/FrontendCassette/        the cassette target: the cassette and the C file that embeds it (not committed)
Sources/SDBundlerMailbox/        receives the identity that sd-cli bundle writes in AppIdentity.swift
Tests/SampleOAuthLoginTests/
Scripts/                         see Scripts/README.md
```

Run it with `Scripts/Run.py`, and make its distributables with `Scripts/Distribute.py`: the repository doesn't have the compiled pages or the cassette, which they make. The scripts run SwiftDuet's tool, `sd-cli`, with `swift run sd-cli`, so it doesn't need installing. See `Scripts/README.md`.

The organisation follows SwiftDuet's [model project organisation](https://github.com/SwiftDuet/CreateAppAssistant/blob/main/Documentation/ModelProjectOrganization.md).
