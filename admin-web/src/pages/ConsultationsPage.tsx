import { useCallback, useEffect, useState } from 'react';
import { apiRequest, errorMessage } from '../api';
import type { Consultation } from '../types';

function todayLocal(): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
}

export default function ConsultationsPage() {
  const [date, setDate] = useState(todayLocal());
  const [consultations, setConsultations] = useState<Consultation[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const load = useCallback(async (forDate: string) => {
    setLoading(true);
    setError(null);
    try {
      const tzOffset = -new Date().getTimezoneOffset();
      const res = await apiRequest<{ consultations: Consultation[] }>(
        `/medical-records/today-consultations?date=${encodeURIComponent(forDate)}&tzOffset=${tzOffset}`,
      );
      setConsultations(res.consultations);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load(date);
  }, [date, load]);

  return (
    <div>
      <h1>Konsultasi Hari Ini</h1>
      <p className="muted">
        Tampilan read-only. Rekam medis tidak dapat diedit atau dihapus dari
        panel admin.
      </p>
      <div className="toolbar">
        <label>
          Tanggal
          <input
            type="date"
            value={date}
            onChange={(e) => setDate(e.target.value)}
          />
        </label>
        <button
          type="button"
          className="secondary"
          onClick={() => void load(date)}
        >
          Muat ulang
        </button>
      </div>
      {error && (
        <div className="error-box" role="alert">
          {error}
        </div>
      )}
      <section className="panel">
        {loading ? (
          <p>Memuat…</p>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Waktu</th>
                  <th>Pasien</th>
                  <th>Pemeriksa</th>
                  <th>Fasilitas</th>
                  <th>Keluhan</th>
                  <th>Diagnosis</th>
                  <th>Resep</th>
                </tr>
              </thead>
              <tbody>
                {consultations.map((c) => (
                  <tr key={c.id}>
                    <td>{new Date(c.createdAt).toLocaleString('id-ID')}</td>
                    <td>{c.patient.fullName}</td>
                    <td>
                      {c.examiner.fullName} ({c.examiner.role})
                    </td>
                    <td>{c.facilityName}</td>
                    <td>{c.subjective}</td>
                    <td>{c.assessmentDiagnosis ?? '-'}</td>
                    <td>
                      {c.prescriptions.length === 0
                        ? '-'
                        : c.prescriptions
                            .map((p) => `${p.medicineName} (${p.dosage})`)
                            .join(', ')}
                    </td>
                  </tr>
                ))}
                {consultations.length === 0 && (
                  <tr>
                    <td colSpan={7}>Tidak ada konsultasi pada tanggal ini.</td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}
