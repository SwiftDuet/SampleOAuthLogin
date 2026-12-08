import { useEffect, useRef } from 'preact/hooks'
import { InstanceWindow, type InstanceWindowView, type LoginSessionField } from '../bridge/InstanceWindow'
import { connected, useView } from '../useView'
import './page.css'

const initial: InstanceWindowView = { phase: 'signedOut', steps: [], hasRefreshToken: false }

// The instance's window: what the application itself sees during the login, step by step.
export function Page() {
  const view = useView(InstanceWindow, initial)
  const signedIn = view.phase === 'signedIn'

  // The latest step comes into view as it's added.
  const end = useRef<HTMLDivElement>(null)
  useEffect(() => end.current?.scrollIntoView({ behavior: 'smooth' }), [view.steps.length])

  return (
    <>
      <header>
        <p class="eyebrow">Instance</p>
        <h1>What the application sees</h1>
        <div class="row toolbar">
          <span class={signedIn ? 'status on' : 'status'}>{phaseNames[view.phase]}</span>
          <span class="spacer" />
          {/* Requests that the application makes with its tokens, outside the browser. */}
          <button disabled={!signedIn || !view.hasRefreshToken} onClick={() => connected && InstanceWindow.refresh()}>
            Refresh token
          </button>
          <button disabled={!signedIn} onClick={() => connected && InstanceWindow.callUserInfo()}>
            Call userinfo
          </button>
        </div>
      </header>
      <main>
        {view.steps.length === 0 ? (
          <p class="muted empty">Nothing yet. Log in from the user's window.</p>
        ) : (
          <ol class="steps">
            {view.steps.map((step, index) => (
              <li key={index} class={step.failed ? 'failed' : undefined}>
                <h3>{step.title}</h3>
                <p class="muted">{step.note}</p>
                {step.fields.map(field => (
                  <Field field={field} key={field.name} />
                ))}
              </li>
            ))}
          </ol>
        )}
        <div ref={end} />
      </main>
    </>
  )
}

/** The phases' names, as the toolbar shows them. */
const phaseNames: Record<InstanceWindowView['phase'], string> = {
  signedOut: 'Signed out',
  waitingForBrowser: 'Waiting for the browser',
  exchangingCode: 'Exchanging the code',
  signedIn: 'Signed in',
}

/** A value, with its name, which a click copies. */
function Field({ field }: { field: LoginSessionField }) {
  const isBlock = field.value.includes('\n') || field.value.length > 72
  return (
    <div class="field">
      <div class="row">
        <code class="name">{field.name}</code>
        {/* Swift copies it: each webview has its own rules for navigator.clipboard. */}
        <button class="quiet copy" onClick={() => connected && InstanceWindow.copy(field.value)}>
          Copy
        </button>
      </div>
      {isBlock ? <pre class="value">{field.value}</pre> : <code class="value">{field.value}</code>}
    </div>
  )
}
