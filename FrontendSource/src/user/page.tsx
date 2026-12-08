import { UserWindow, type UserWindowView } from '../bridge/UserWindow'
import { connected, useView } from '../useView'
import './page.css'

const initial: UserWindowView = { phase: 'signedOut', isConfigured: false }

// The user's window: all that the user of the application sees, the button that logs in, and who is logged in.
export function Page() {
  const view = useView(UserWindow, initial)

  return (
    <>
      <header>
        <p class="eyebrow">User</p>
        <h1>SampleOAuthLogin</h1>
        <p>What the user of the application sees.</p>
      </header>
      <main class="center">
        <Content view={view} />
        {view.error && <p class="error">{view.error}</p>}
      </main>
    </>
  )
}

/** What the user sees at each phase of the login. */
function Content({ view }: { view: UserWindowView }) {
  switch (view.phase) {
    case 'signedOut':
      return (
        <>
          {/* Swift opens Google's sign-in page in the browser, and waits for it to come back. */}
          <button class="google" disabled={!view.isConfigured} onClick={() => connected && UserWindow.logIn()}>
            Log-in with Google
          </button>
          {!view.isConfigured && <p class="muted">Configure the client in the Developer window first.</p>}
        </>
      )
    case 'waitingForBrowser':
      return (
        <>
          <div class="row">
            <div class="spinner" />
            <span>Continue in your browser</span>
          </div>
          <button class="quiet" onClick={() => connected && UserWindow.cancel()}>
            Cancel
          </button>
        </>
      )
    case 'exchangingCode':
      return (
        <div class="row">
          <div class="spinner" />
          <span>Signing in…</span>
        </div>
      )
    case 'signedIn':
      return (
        <>
          <Avatar user={view.user} />
          <div class="who">
            <strong>{view.user?.name}</strong>
            <span class="muted">{view.user?.email}</span>
          </div>
          <button onClick={() => connected && UserWindow.logOut()}>Log out</button>
        </>
      )
  }
}

/** The user's picture, or their initial when there's none. */
function Avatar({ user }: { user: UserWindowView['user'] }) {
  if (user?.picture) {
    return <img class="avatar" src={user.picture} alt="" referrerpolicy="no-referrer" />
  }
  return <div class="avatar">{user?.name.charAt(0).toUpperCase()}</div>
}
