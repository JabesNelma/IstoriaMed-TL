import { useState, type FormEvent } from 'react';
import { apiRequest, errorMessage, saveSession } from '../api';
import type { Session } from '../types';

export default function LoginPage({
  onLogin,
}: {
  onLogin: (session: Session) => void;
}) {
  const [identifier, setIdentifier] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setLoading(true);
    try {
      const session = await apiRequest<Session>('/auth/login', {
        method: 'POST',
        auth: false,
        body: { identifier, password },
      });
      if (
        session.user.role !== 'HOSPITAL_ADMIN' &&
        session.user.role !== 'SUPER_ADMIN'
      ) {
        setError('Akun ini bukan admin rumah sakit atau super admin.');
        return;
      }
      saveSession(session);
      onLogin(session);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="login-page">
      <form className="login-card" onSubmit={handleSubmit}>
        <h1>IstoriaMed-TL Admin</h1>
        <p className="muted">Masuk dengan email atau username admin.</p>
        <label>
          Email atau username
          <input
            value={identifier}
            onChange={(e) => setIdentifier(e.target.value)}
            autoComplete="username"
            required
          />
        </label>
        <label>
          Password
          <input
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            autoComplete="current-password"
            required
          />
        </label>
        {error && (
          <div className="error-box" role="alert">
            {error}
          </div>
        )}
        <button type="submit" disabled={loading}>
          {loading ? 'Memproses…' : 'Masuk'}
        </button>
      </form>
    </div>
  );
}
