import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { apiRequest, errorMessage } from '../api';
import type { Facility, Role, Session, UserRow } from '../types';

const STAFF_ROLES: Role[] = [
  'DOCTOR',
  'NURSE',
  'MIDWIFE',
  'HOSPITAL_ADMIN',
  'SUPER_ADMIN',
];

const EMPTY_FORM = {
  email: '',
  username: '',
  password: '',
  fullName: '',
  role: 'DOCTOR' as Role,
  facilityId: '',
};

export default function UsersPage({ session }: { session: Session }) {
  const [users, setUsers] = useState<UserRow[]>([]);
  const [facilities, setFacilities] = useState<Facility[]>([]);
  const [form, setForm] = useState({ ...EMPTY_FORM });
  const [drafts, setDrafts] = useState<
    Record<string, { role: Role; facilityId: string }>
  >({});
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      const rows = await apiRequest<UserRow[]>('/users');
      setUsers(rows);
      const nextDrafts: Record<string, { role: Role; facilityId: string }> = {};
      for (const user of rows) {
        nextDrafts[user.id] = {
          role: user.role,
          facilityId: user.facilityId ?? '',
        };
      }
      setDrafts(nextDrafts);
    } catch (err) {
      setError(errorMessage(err));
    }
  }, []);

  useEffect(() => {
    void load();
    apiRequest<Facility[]>('/facilities')
      .then(setFacilities)
      .catch((err) => setError(errorMessage(err)));
  }, [load]);

  async function handleCreate(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setSuccess(null);
    try {
      if (form.role !== 'SUPER_ADMIN' && !form.facilityId) {
        setError('Pilih fasilitas untuk akun staf ini.');
        return;
      }
      const payload: Record<string, unknown> = {
        email: form.email,
        username: form.username,
        password: form.password,
        fullName: form.fullName,
        role: form.role,
      };
      if (form.facilityId) payload.facilityId = form.facilityId;
      const created = await apiRequest<UserRow>('/users', {
        method: 'POST',
        body: payload,
      });
      setSuccess(`Akun ${created.username} (${created.role}) dibuat.`);
      setForm({ ...EMPTY_FORM });
      await load();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  async function saveRole(user: UserRow) {
    setError(null);
    setSuccess(null);
    const draft = drafts[user.id];
    if (!draft) return;
    try {
      await apiRequest(`/users/${user.id}`, {
        method: 'PATCH',
        body: {
          role: draft.role,
          facilityId: draft.facilityId || null,
        },
      });
      setSuccess(`Role/fasilitas ${user.username} diperbarui.`);
      await load();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  return (
    <div>
      <h1>Pengguna &amp; Role</h1>
      <p className="muted">
        Khusus SUPER_ADMIN: membuat admin RS/tenaga medis dan mengubah role
        atau fasilitas.
      </p>
      {error && (
        <div className="error-box" role="alert">
          {error}
        </div>
      )}
      {success && (
        <div className="success-box" role="status">
          {success}
        </div>
      )}

      <section className="panel">
        <h2>Buat Akun Staf</h2>
        <form className="form-grid" onSubmit={handleCreate}>
          <label>
            Email *
            <input
              type="email"
              required
              value={form.email}
              onChange={(e) => setForm({ ...form, email: e.target.value })}
            />
          </label>
          <label>
            Username *
            <input
              required
              value={form.username}
              onChange={(e) => setForm({ ...form, username: e.target.value })}
            />
          </label>
          <label>
            Password * (min 8)
            <input
              type="password"
              minLength={8}
              required
              value={form.password}
              onChange={(e) => setForm({ ...form, password: e.target.value })}
            />
          </label>
          <label>
            Nama lengkap *
            <input
              required
              value={form.fullName}
              onChange={(e) => setForm({ ...form, fullName: e.target.value })}
            />
          </label>
          <label>
            Role *
            <select
              value={form.role}
              onChange={(e) =>
                setForm({ ...form, role: e.target.value as Role })
              }
            >
              {STAFF_ROLES.map((role) => (
                <option key={role} value={role}>
                  {role}
                </option>
              ))}
            </select>
          </label>
          <label>
            Fasilitas
            <select
              value={form.facilityId}
              onChange={(e) =>
                setForm({ ...form, facilityId: e.target.value })
              }
            >
              <option value="">Tanpa fasilitas</option>
              {facilities.map((f) => (
                <option key={f.id} value={f.id}>
                  {f.name} ({f.code})
                </option>
              ))}
            </select>
          </label>
          <div className="form-actions">
            <button type="submit">Buat Akun</button>
          </div>
        </form>
      </section>

      <section className="panel">
        <h2>Daftar Pengguna</h2>
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Nama</th>
                <th>Email / Username</th>
                <th>Role</th>
                <th>Fasilitas</th>
                <th>Status</th>
                <th>Aksi</th>
              </tr>
            </thead>
            <tbody>
              {users.map((user) => {
                const draft = drafts[user.id] ?? {
                  role: user.role,
                  facilityId: user.facilityId ?? '',
                };
                const isSelf = user.id === session.user.id;
                return (
                  <tr key={user.id}>
                    <td>
                      {user.fullName}
                      {isSelf ? ' (Anda)' : ''}
                    </td>
                    <td>
                      {user.email}
                      <br />
                      <span className="muted">{user.username}</span>
                    </td>
                    <td>
                      {user.role === 'PATIENT' ? (
                        user.role
                      ) : (
                        <select
                          aria-label={`Role ${user.username}`}
                          value={draft.role}
                          onChange={(e) =>
                            setDrafts({
                              ...drafts,
                              [user.id]: {
                                ...draft,
                                role: e.target.value as Role,
                              },
                            })
                          }
                        >
                          {STAFF_ROLES.map((role) => (
                            <option key={role} value={role}>
                              {role}
                            </option>
                          ))}
                        </select>
                      )}
                    </td>
                    <td>
                      {user.role === 'PATIENT' ? (
                        user.facility?.name ?? '-'
                      ) : (
                        <select
                          aria-label={`Fasilitas ${user.username}`}
                          value={draft.facilityId}
                          onChange={(e) =>
                            setDrafts({
                              ...drafts,
                              [user.id]: {
                                ...draft,
                                facilityId: e.target.value,
                              },
                            })
                          }
                        >
                          <option value="">Tanpa fasilitas</option>
                          {facilities.map((f) => (
                            <option key={f.id} value={f.id}>
                              {f.name} ({f.code})
                            </option>
                          ))}
                        </select>
                      )}
                    </td>
                    <td>{user.isActive ? 'Aktif' : 'Nonaktif'}</td>
                    <td>
                      {user.role !== 'PATIENT' && (
                        <button
                          type="button"
                          className="small"
                          onClick={() => void saveRole(user)}
                        >
                          Simpan
                        </button>
                      )}
                    </td>
                  </tr>
                );
              })}
              {users.length === 0 && (
                <tr>
                  <td colSpan={6}>Belum ada pengguna.</td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
