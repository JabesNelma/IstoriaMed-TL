import { useEffect, useState } from 'react';
import { apiRequest, errorMessage } from '../api';

export default function DashboardPage() {
  const [totalPatients, setTotalPatients] = useState<number | null>(null);
  const [todayCount, setTodayCount] = useState<number | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    async function load() {
      try {
        const tzOffset = -new Date().getTimezoneOffset();
        const stats = await apiRequest<{ totalPatients: number }>(
          '/patients/stats',
        );
        const today = await apiRequest<{ consultations: unknown[] }>(
          `/medical-records/today-consultations?tzOffset=${tzOffset}`,
        );
        if (!active) return;
        setTotalPatients(stats.totalPatients);
        setTodayCount(today.consultations.length);
      } catch (err) {
        if (active) setError(errorMessage(err));
      }
    }
    void load();
    return () => {
      active = false;
    };
  }, []);

  return (
    <div>
      <h1>Dashboard</h1>
      <p className="muted">Ringkasan operasional fasilitas Anda.</p>
      {error && (
        <div className="error-box" role="alert">
          {error}
        </div>
      )}
      <div className="stat-grid">
        <div className="stat-card">
          <span className="stat-label">Jumlah Pasien</span>
          <span className="stat-value">
            {totalPatients === null ? '…' : totalPatients}
          </span>
        </div>
        <div className="stat-card">
          <span className="stat-label">Konsultasi Hari Ini</span>
          <span className="stat-value">
            {todayCount === null ? '…' : todayCount}
          </span>
        </div>
      </div>
    </div>
  );
}
