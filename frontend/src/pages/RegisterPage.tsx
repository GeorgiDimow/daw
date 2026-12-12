import { Link } from 'react-router'

import { login, register } from '../api'
import { AuthForm } from '../components/AuthForm'

export function RegisterPage({ onSignedIn }: { onSignedIn: (token: string) => void }) {
  return (
    <AuthForm
      title="Create account"
      submitLabel="Create account"
      newPassword
      onSubmit={async (email, password) => {
        await register(email, password)
        onSignedIn(await login(email, password))
      }}
      footer={
        <>
          Already registered? <Link to="/login">Log in</Link>
        </>
      }
    />
  )
}
