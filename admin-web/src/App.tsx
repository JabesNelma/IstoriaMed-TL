import { useState } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import { clearSession, readSession } from './api';
import Layout from './components/Layout';
import type { Session } from './types';
import ConsultationsPage from './pages/ConsultationsPage';
import DashboardPage from './pages/DashboardPage';
import LoginPage from './pages/LoginPage';
import PatientsPage from './pages/PatientsPage';
import SchedulesPage from './pages/SchedulesPage';
import StocksPage from './pages/StocksPage';
import UsersPage from './pages/UsersPage';

export default function App() {
  const [session, setSession] = useState<Session | null>(() => readSession());

  if (!session) {
    return (
      <Routes>
        <Route
          path="/login"
          element={<LoginPage onLogin={(s) => setSession(s)} />}
        />
        <Route path="*" element={<Navigate to="/login" replace />} />
      </Routes>
    );
  }

  const logout = () => {
    clearSession();
    setSession(null);
  };
  const isSuperAdmin = session.user.role === 'SUPER_ADMIN';
  const isAdmin =
    session.user.role === 'SUPER_ADMIN' ||
    session.user.role === 'HOSPITAL_ADMIN';

  if (!isAdmin) {
    return (
      <div className="centered-card">
        <h1>Akses ditolak</h1>
        <p>Panel ini hanya untuk HOSPITAL_ADMIN atau SUPER_ADMIN.</p>
        <button onClick={logout}>Keluar</button>
      </div>
    );
  }

  return (
    <Routes>
      <Route element={<Layout session={session} onLogout={logout} />}>
        <Route path="/" element={<DashboardPage />} />
        <Route path="/patients" element={<PatientsPage session={session} />} />
        <Route path="/consultations" element={<ConsultationsPage />} />
        <Route path="/stocks" element={<StocksPage session={session} />} />
        <Route
          path="/schedules"
          element={<SchedulesPage session={session} />}
        />
        {isSuperAdmin ? (
          <Route path="/users" element={<UsersPage session={session} />} />
        ) : (
          <Route path="/users" element={<Navigate to="/" replace />} />
        )}
        <Route path="/login" element={<Navigate to="/" replace />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}
