import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { apiRequest, errorMessage } from '../api';
import type { Facility, Patient, Session } from '../types';

const EMPTY_FORM = {
  fullName: '',
  birthDate: '',
  gender: '',
  bloodType: '',
  allergies: '',
  phone: '',
  municipality: '',
  postu: '',
  suco: '',
  aldeia: '',
  facilityId: '',
};

export default function PatientsPage({ session }: { session: Session }) {
  const isSuperAdmin = session.user.role === 'SUPER_ADMIN';
  const [patients, setPatients] = useState<Patient[]>([]);
  const [facilities, setFacilities] = useState<Facility[]>([]);
  const [search, setSearch] = useState('');
  const [form, setForm] = useState({ ...EMPTY_FORM });
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const load = useCallback(async (searchTerm = search) => {
    try {
      const query = searchTerm ? `?search=${encodeURIComponent(searchTerm)}` : '';
      const rows = await apiRequest<Patient[]>(`/patients${query}`);
      setPatients(rows);
    } catch (err) {
      setError(errorMessage(err));
    }
  }, [search]);

  useEffect(() => {
    void load('');
    if (isSuperAdmin) {
      apiRequest<Facility[]>('/facilities')
        .then(setFacilities)
        .catch((err) => setError(errorMessage(err)));
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [isSuperAdmin]);

  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setSuccess(null);
    setLoading(true);
    try {
      const payload: Record<string, string> = { fullName: form.fullName };
      for (const key of [
        'birthDate',
        'gender',
        'bloodType',
        'allergies',
        'phone',
        'municipality',
        'postu',
        'suco',
        'aldeia',
      ] as const) {
        if (form[key].trim() !== '') payload[key] = form[key].trim();
      }
      if (isSuperAdmin) {
        if (!form.facilityId) {
          setError('Pilih fasilitas terlebih dahulu.');
          setLoading(false);
          return;
        }
        payload.facilityId = form.facilityId;
      }
      const created = await apiRequest<Patient>('/patients', {
        method: 'POST',
        body: payload,
      });
      setSuccess(`Pasien ${created.fullName} berhasil ditambahkan.`);
      setForm({ ...EMPTY_FORM });
      await load('');
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  return (
    <div>
      <h1>Pasien</h1>
      <p className="muted">
        Daftar pasien fasilitas dan pendaftaran pasien baru oleh admin.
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
        <h2>Tambah Pasien</h2>
        <form className="form-grid" onSubmit={handleSubmit}>
          <label>
            Nama lengkap *
            <input
              required
              value={form.fullName}
              onChange={(e) => setForm({ ...form, fullName: e.target.value })}
            />
          </label>
          <label>
            Tanggal lahir
            <input
              type="date"
              value={form.birthDate}
              onChange={(e) => setForm({ ...form, birthDate: e.target.value })}
            />
          </label>
          <label>
            Jenis kelamin
            <select
              value={form.gender}
              onChange={(e) => setForm({ ...form, gender: e.target.value })}
            >
              <option value="">Tidak diketahui</option>
              <option value="female">Perempuan</option>
              <option value="male">Laki-laki</option>
              <option value="other">Lainnya</option>
            </select>
          </label>
          <label>
            Golongan darah
            <select
              value={form.bloodType}
              onChange={(e) => setForm({ ...form, bloodType: e.target.value })}
            >
              <option value="">Tidak diketahui</option>
              {['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'].map((b) => (
                <option key={b} value={b}>
                  {b}
                </option>
              ))}
            </select>
          </label>
          <label>
            Telepon
            <input
              value={form.phone}
              onChange={(e) => setForm({ ...form, phone: e.target.value })}
            />
          </label>
          <label>
            Alergi
            <input
              value={form.allergies}
              onChange={(e) => setForm({ ...form, allergies: e.target.value })}
            />
          </label>
          <label>
            Município
            <input
              value={form.municipality}
              onChange={(e) =>
                setForm({ ...form, municipality: e.target.value })
              }
            />
          </label>
          <label>
            Postu
            <input
              value={form.postu}
              onChange={(e) => setForm({ ...form, postu: e.target.value })}
            />
          </label>
          <label>
            Suco
            <input
              value={form.suco}
              onChange={(e) => setForm({ ...form, suco: e.target.value })}
            />
          </label>
          <label>
            Aldeia
            <input
              value={form.aldeia}
              onChange={(e) => setForm({ ...form, aldeia: e.target.value })}
            />
          </label>
          {isSuperAdmin && (
            <label>
              Fasilitas *
              <select
                required
                value={form.facilityId}
                onChange={(e) =>
                  setForm({ ...form, facilityId: e.target.value })
                }
              >
                <option value="">Pilih fasilitas</option>
                {facilities.map((f) => (
                  <option key={f.id} value={f.id}>
                    {f.name} ({f.code})
                  </option>
                ))}
              </select>
            </label>
          )}
          <div className="form-actions">
            <button type="submit" disabled={loading}>
              {loading ? 'Menyimpan…' : 'Tambah Pasien'}
            </button>
          </div>
        </form>
      </section>

      <section className="panel">
        <div className="panel-header">
          <h2>Daftar Pasien</h2>
          <form
            className="inline-form"
            onSubmit={(e) => {
              e.preventDefault();
              void load(search);
            }}
          >
            <label className="sr-only" htmlFor="patient-search">
              Cari pasien
            </label>
            <input
              id="patient-search"
              placeholder="Cari nama…"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
            <button type="submit" className="secondary">
              Cari
            </button>
          </form>
        </div>
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Nama</th>
                <th>Tanggal lahir</th>
                <th>Jenis kelamin</th>
                <th>Golongan darah</th>
                <th>Alergi</th>
                <th>Telepon</th>
                {isSuperAdmin && <th>Fasilitas</th>}
              </tr>
            </thead>
            <tbody>
              {patients.map((p) => (
                <tr key={p.id}>
                  <td>{p.fullName}</td>
                  <td>{p.birthDate ? p.birthDate.slice(0, 10) : '-'}</td>
                  <td>{p.gender ?? '-'}</td>
                  <td>{p.bloodType ?? '-'}</td>
                  <td>{p.allergies ?? '-'}</td>
                  <td>{p.phone ?? '-'}</td>
                  {isSuperAdmin && <td>{p.facility?.name ?? '-'}</td>}
                </tr>
              ))}
              {patients.length === 0 && (
                <tr>
                  <td colSpan={isSuperAdmin ? 7 : 6}>Belum ada pasien.</td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
