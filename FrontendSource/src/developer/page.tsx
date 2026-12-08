import { useEffect, useState } from 'preact/hooks'
import { DeveloperWindow, type DeveloperWindowView } from '../bridge/DeveloperWindow'
import { connected, useView } from '../useView'
import './page.css'

const initial: DeveloperWindowView = { clientID: '', clientSecret: '', scopes: [], isConfigured: false }

// The developer's window: the client's ID and secret, which the developer creates in the Google Cloud Console.
export function Page() {
  const view = useView(DeveloperWindow, initial)
  const [clientID, setClientID] = useState('')
  const [clientSecret, setClientSecret] = useState('')
  const [showsSecret, setShowsSecret] = useState(false)

  // The fields start with what Swift has, as when the page is reloaded.
  useEffect(() => {
    setClientID(view.clientID)
    setClientSecret(view.clientSecret)
  }, [view.clientID, view.clientSecret])

  // The secret's field, shown as text or hidden.
  const secretField = {
    value: clientSecret,
    onInput: (event: { currentTarget: HTMLInputElement }) => setClientSecret(event.currentTarget.value),
    placeholder: 'GOCSPX-…',
    spellcheck: false,
    autocomplete: 'off',
  }

  const isChanged = clientID.trim() !== view.clientID || clientSecret.trim() !== view.clientSecret
  const save = (event: Event) => {
    event.preventDefault()
    // The values go to Swift, which keeps them in memory only, for the next login.
    if (connected) DeveloperWindow.configure(clientID, clientSecret)
  }

  return (
    <>
      <header>
        <p class="eyebrow">Developer</p>
        <h1>Google OAuth client</h1>
        <p>What the application needs from the Google Cloud Console.</p>
      </header>
      <main>
        <form class="credentials" onSubmit={save}>
          <label>
            <span>client_id</span>
            <input
              value={clientID}
              onInput={event => setClientID(event.currentTarget.value)}
              placeholder="1234-abcd.apps.googleusercontent.com"
              spellcheck={false}
              autocomplete="off"
            />
          </label>
          <label>
            <span>client_secret</span>
            <div class="secret">
              {showsSecret ? <input type="text" {...secretField} /> : <input type="password" {...secretField} />}
              <button type="button" class="quiet" onClick={() => setShowsSecret(!showsSecret)}>
                {showsSecret ? 'Hide' : 'Show'}
              </button>
            </div>
          </label>
          <div class="row">
            <button type="submit" class="primary" disabled={!isChanged}>
              Save
            </button>
            <span class={view.isConfigured ? 'status on' : 'status'}>
              {view.isConfigured ? 'Configured' : 'Not configured'}
            </span>
          </div>
          <p class="muted">Kept in memory only, until the application quits.</p>
        </form>

        <section>
          <h2>Scopes</h2>
          <div class="row">
            {view.scopes.map(scope => (
              <span class="chip" key={scope}>
                {scope}
              </span>
            ))}
          </div>
        </section>

        <section>
          <h2>Setup</h2>
          <ol class="setup">
            <li>
              In the{' '}
              <a href="https://console.cloud.google.com/auth/clients" target="_blank">
                Google Auth Platform
              </a>
              , create a client of type <b>Desktop app</b>.
            </li>
            <li>Copy its client ID and secret here.</li>
            <li>
              While the app is in testing, add your account under <b>Audience › Test users</b>.
            </li>
          </ol>
          <p class="muted">
            A desktop client needs no redirect URI: Google accepts any port on <code>127.0.0.1</code>.
          </p>
        </section>
      </main>
    </>
  )
}
