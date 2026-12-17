import { NavLink, Outlet } from 'react-router-dom';
import type { Session } from '../types';

export default function Layout({
  session,
  onLogout,
}: {
  session: Session;
  onLogout: () => void;
}) {
  const isSuperAdmin = session.user.role === 'SUPER_ADMIN';
  return (
    <div className="app-shell">
      <aside className="sidebar">
        <div className="brand">
          <strong>IstoriaMed-TL</strong>
          <span>Admin Panel</span>
        </div>
        <nav aria-label="Navigasi utama">
          <NavLink to="/" end>
            Dashboard
          </NavLink>
          <NavLink to="/patients">Pasien</NavLink>
          <NavLink to="/consultations">Konsultasi Hari Ini</NavLink>
          <NavLink to="/stocks">Stok Obat</NavLink>
          <NavLink to="/schedules">Jadwal Dokter</NavLink>
          {isSuperAdmin && <NavLink to="/users">Pengguna &amp; Role</NavLink>}
        </nav>
        <div className="session-box">
          <div className="session-name">{session.user.fullName}</div>
          <div className="session-role">
            {session.user.role.replace('_', ' ')}
            {session.user.facility ? ` · ${session.user.facility.name}` : ''}
          </div>
          <button type="button" className="secondary" onClick={onLogout}>
            Keluar
          </button>
        </div>
      </aside>
      <main className="content">
        <Outlet />
      </main>
    </div>
  );
}
