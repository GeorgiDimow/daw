import { Link } from 'react-router'

import { login } from '../api'
import { AuthForm } from '../components/AuthForm'

export function LoginPage({ onSignedIn }: { onSignedIn: (token: string) => void }) {
  return (
    <AuthForm
      title="Log in"
      submitLabel="Log in"
      onSubmit={async (email, password) => onSignedIn(await login(email, password))}
      footer={
        <>
          New here? <Link to="/register">Create an account</Link>
        </>
      }
    />
  )
}
