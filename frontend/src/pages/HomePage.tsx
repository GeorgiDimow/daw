import { useEffect, useState } from 'react'

import { ApiError, fetchCurrentUser, type User } from '../api'

type Props = { token: string; onSignOut: () => void }

export function HomePage({ token, onSignOut }: Props) {
  const [user, setUser] = useState<User | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [attempt, setAttempt] = useState(0)

  useEffect(() => {
    const controller = new AbortController()
    fetchCurrentUser(token, controller.signal)
      .then(setUser)
      .catch((err: Error) => {
        if (controller.signal.aborted) return
        // Only a rejected token ends the session; an outage should not log people out.
        if (err instanceof ApiError && err.status === 401) onSignOut()
        else setError(err.message)
      })
    return () => controller.abort()
  }, [token, attempt, onSignOut])

  function retry() {
    setError(null)
    setAttempt((n) => n + 1)
  }

  return (
    <main className="card">
      <h1>DAW</h1>
      {error ? (
        <>
          <p className="error" role="alert">
            {error}
          </p>
          <button onClick={retry}>Try again</button>
        </>
      ) : user ? (
        <>
          <p>Signed in as {user.email}</p>
          <p className="hint">The studio will live here.</p>
        </>
      ) : (
        <p>Loading…</p>
      )}
      <button className="secondary" onClick={onSignOut}>
        Log out
      </button>
    </main>
  )
}
