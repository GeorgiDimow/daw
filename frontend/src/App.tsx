import { useCallback, useState } from 'react'
import { Navigate, Route, Routes } from 'react-router'

import { HomePage } from './pages/HomePage'
import { LoginPage } from './pages/LoginPage'
import { RegisterPage } from './pages/RegisterPage'

// sessionStorage survives a reload but not closing the tab. Scripts can still read it, so
// an httpOnly cookie is the thing to move to before this is exposed publicly.
const TOKEN_KEY = 'daw.token'

export function App() {
  const [token, setToken] = useState(() => sessionStorage.getItem(TOKEN_KEY))

  const signIn = useCallback((value: string) => {
    sessionStorage.setItem(TOKEN_KEY, value)
    setToken(value)
  }, [])

  const signOut = useCallback(() => {
    sessionStorage.removeItem(TOKEN_KEY)
    setToken(null)
  }, [])

  // Signing in or out re-renders these routes, which performs the redirect.
  return (
    <Routes>
      <Route
        path="/login"
        element={token ? <Navigate to="/" replace /> : <LoginPage onSignedIn={signIn} />}
      />
      <Route
        path="/register"
        element={token ? <Navigate to="/" replace /> : <RegisterPage onSignedIn={signIn} />}
      />
      <Route
        path="/"
        element={
          token ? <HomePage token={token} onSignOut={signOut} /> : <Navigate to="/login" replace />
        }
      />
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
