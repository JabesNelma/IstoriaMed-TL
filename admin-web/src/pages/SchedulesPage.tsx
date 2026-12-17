import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { apiRequest, errorMessage } from '../api';
import type { DoctorSchedule, Facility, Session } from '../types';

interface DoctorOption {
  id: string;
  fullName: string;
  facilityId: string | null;
}

const EMPTY_FORM = {
  doctorId: '',
  scheduleDate: '',
  startTime: '08:00',
  endTime: '16:00',
  isPresent: false,
  facilityId: '',
};

export default function SchedulesPage({ session }: { session: Session }) {
  const isSuperAdmin = session.user.role === 'SUPER_ADMIN';
  const [schedules, setSchedules] = useState<DoctorSchedule[]>([]);
  const [doctors, setDoctors] = useState<DoctorOption[]>([]);
  const [facilities, setFacilities] = useState<Facility[]>([]);
  const [filters, setFilters] = useState({
    date: '',
    fromTime: '',
    toTime: '',
    isPresent: '',
  });
  const [form, setForm] = useState({ ...EMPTY_FORM });
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const loadSchedules = useCallback(async () => {
    try {
      const params = new URLSearchParams();
      if (filters.date) params.set('date', filters.date);
      if (filters.fromTime) params.set('fromTime', filters.fromTime);
      if (filters.toTime) params.set('toTime', filters.toTime);
      if (filters.isPresent) params.set('isPresent', filters.isPresent);
      const qs = params.toString();
      setSchedules(
        await apiRequest<DoctorSchedule[]>(
          `/doctor-schedules${qs ? `?${qs}` : ''}`,
        ),
      );
    } catch (err) {
      setError(errorMessage(err));
    }
  }, [filters]);

  useEffect(() => {
    apiRequest<DoctorOption[]>('/users/doctors')
      .then(setDoctors)
      .catch((err) => setError(errorMessage(err)));
    if (isSuperAdmin) {
      apiRequest<Facility[]>('/facilities')
        .then(setFacilities)
        .catch((err) => setError(errorMessage(err)));
    }
  }, [isSuperAdmin]);

  useEffect(() => {
    void loadSchedules();
  }, [loadSchedules]);

  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setSuccess(null);
    try {
      const payload: Record<string, unknown> = {
        doctorId: form.doctorId,
        scheduleDate: form.scheduleDate,
        startTime: form.startTime,
        endTime: form.endTime,
        isPresent: form.isPresent,
      };
      if (isSuperAdmin) {
        if (!form.facilityId) {
          setError('Pilih fasilitas terlebih dahulu.');
          return;
        }
        payload.facilityId = form.facilityId;
      }
      await apiRequest('/doctor-schedules', { method: 'POST', body: payload });
      setSuccess('Jadwal dokter ditambahkan.');
      setForm({ ...EMPTY_FORM });
      await loadSchedules();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  async function togglePresence(schedule: DoctorSchedule) {
    setError(null);
    try {
      await apiRequest(`/doctor-schedules/${schedule.id}`, {
        method: 'PATCH',
        body: { isPresent: !schedule.isPresent },
      });
      await loadSchedules();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  async function remove(id: string) {
    if (!window.confirm('Hapus jadwal dokter ini?')) return;
    setError(null);
    try {
      await apiRequest(`/doctor-schedules/${id}`, { method: 'DELETE' });
      await loadSchedules();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  return (
    <div>
      <h1>Jadwal &amp; Kehadiran Dokter</h1>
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
        <h2>Tambah Jadwal</h2>
        <form className="form-grid" onSubmit={handleSubmit}>
          <label>
            Dokter *
            <select
              required
              value={form.doctorId}
              onChange={(e) => setForm({ ...form, doctorId: e.target.value })}
            >
              <option value="">Pilih dokter</option>
              {doctors.map((d) => (
                <option key={d.id} value={d.id}>
                  {d.fullName}
                </option>
              ))}
            </select>
          </label>
          <label>
            Tanggal *
            <input
              type="date"
              required
              value={form.scheduleDate}
              onChange={(e) =>
                setForm({ ...form, scheduleDate: e.target.value })
              }
            />
          </label>
          <label>
            Jam mulai *
            <input
              type="time"
              required
              value={form.startTime}
              onChange={(e) => setForm({ ...form, startTime: e.target.value })}
            />
          </label>
          <label>
            Jam selesai *
            <input
              type="time"
              required
              value={form.endTime}
              onChange={(e) => setForm({ ...form, endTime: e.target.value })}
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
          <label className="checkbox-label">
            <input
              type="checkbox"
              checked={form.isPresent}
              onChange={(e) =>
                setForm({ ...form, isPresent: e.target.checked })
              }
            />
            Hadir
          </label>
          <div className="form-actions">
            <button type="submit">Tambah Jadwal</button>
          </div>
        </form>
      </section>

      <section className="panel">
        <div className="panel-header">
          <h2>Daftar Jadwal</h2>
        </div>
        <div className="filter-grid">
          <label>
            Tanggal
            <input
              type="date"
              value={filters.date}
              onChange={(e) => setFilters({ ...filters, date: e.target.value })}
            />
          </label>
          <label>
            Dari jam
            <input
              type="time"
              value={filters.fromTime}
              onChange={(e) =>
                setFilters({ ...filters, fromTime: e.target.value })
              }
            />
          </label>
          <label>
            Sampai jam
            <input
              type="time"
              value={filters.toTime}
              onChange={(e) =>
                setFilters({ ...filters, toTime: e.target.value })
              }
            />
          </label>
          <label>
            Kehadiran
            <select
              value={filters.isPresent}
              onChange={(e) =>
                setFilters({ ...filters, isPresent: e.target.value })
              }
            >
              <option value="">Semua</option>
              <option value="true">Hadir</option>
              <option value="false">Tidak hadir</option>
            </select>
          </label>
          <button
            type="button"
            className="secondary"
            onClick={() => setFilters({ ...filters })}
          >
            Terapkan
          </button>
        </div>
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Dokter</th>
                <th>Tanggal</th>
                <th>Jam</th>
                <th>Fasilitas</th>
                <th>Kehadiran</th>
                <th>Aksi</th>
              </tr>
            </thead>
            <tbody>
              {schedules.map((s) => (
                <tr key={s.id}>
                  <td>{s.doctor.fullName}</td>
                  <td>{s.scheduleDate.slice(0, 10)}</td>
                  <td>
                    {s.startTime}–{s.endTime}
                  </td>
                  <td>{s.facility?.name ?? '-'}</td>
                  <td>
                    {s.isPresent ? (
                      <span className="badge ok">Hadir</span>
                    ) : (
                      <span className="badge neutral">Tidak hadir</span>
                    )}
                  </td>
                  <td className="actions">
                    <button
                      type="button"
                      className="small secondary"
                      onClick={() => void togglePresence(s)}
                    >
                      Tandai {s.isPresent ? 'Tidak Hadir' : 'Hadir'}
                    </button>
                    <button
                      type="button"
                      className="small danger"
                      onClick={() => void remove(s.id)}
                    >
                      Hapus
                    </button>
                  </td>
                </tr>
              ))}
              {schedules.length === 0 && (
                <tr>
                  <td colSpan={6}>Tidak ada jadwal yang cocok.</td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
