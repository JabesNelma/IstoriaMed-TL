import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { apiRequest, errorMessage } from '../api';
import type { Facility, MedicineStock, Session } from '../types';

const EMPTY_FORM = {
  medicineName: '',
  quantity: '0',
  unit: '',
  minimumQuantity: '0',
  facilityId: '',
};

export default function StocksPage({ session }: { session: Session }) {
  const isSuperAdmin = session.user.role === 'SUPER_ADMIN';
  const [stocks, setStocks] = useState<MedicineStock[]>([]);
  const [facilities, setFacilities] = useState<Facility[]>([]);
  const [form, setForm] = useState({ ...EMPTY_FORM });
  const [editId, setEditId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      setStocks(await apiRequest<MedicineStock[]>('/medicine-stocks'));
    } catch (err) {
      setError(errorMessage(err));
    }
  }, []);

  useEffect(() => {
    void load();
    if (isSuperAdmin) {
      apiRequest<Facility[]>('/facilities')
        .then(setFacilities)
        .catch((err) => setError(errorMessage(err)));
    }
  }, [load, isSuperAdmin]);

  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setSuccess(null);
    try {
      const payload: Record<string, unknown> = {
        medicineName: form.medicineName,
        quantity: Number(form.quantity),
        unit: form.unit,
        minimumQuantity: Number(form.minimumQuantity),
      };
      if (isSuperAdmin && !editId) {
        if (!form.facilityId) {
          setError('Pilih fasilitas terlebih dahulu.');
          return;
        }
        payload.facilityId = form.facilityId;
      }
      if (editId) {
        await apiRequest(`/medicine-stocks/${editId}`, {
          method: 'PATCH',
          body: payload,
        });
        setSuccess('Stok obat diperbarui.');
      } else {
        await apiRequest('/medicine-stocks', { method: 'POST', body: payload });
        setSuccess('Stok obat ditambahkan.');
      }
      setForm({ ...EMPTY_FORM });
      setEditId(null);
      await load();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  async function adjust(id: string, delta: number) {
    setError(null);
    try {
      await apiRequest(`/medicine-stocks/${id}/adjust`, {
        method: 'POST',
        body: { delta },
      });
      await load();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  async function remove(id: string) {
    if (!window.confirm('Hapus item stok obat ini?')) return;
    setError(null);
    try {
      await apiRequest(`/medicine-stocks/${id}`, { method: 'DELETE' });
      await load();
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  function startEdit(stock: MedicineStock) {
    setEditId(stock.id);
    setForm({
      medicineName: stock.medicineName,
      quantity: String(stock.quantity),
      unit: stock.unit,
      minimumQuantity: String(stock.minimumQuantity),
      facilityId: stock.facilityId,
    });
  }

  return (
    <div>
      <h1>Stok Obat</h1>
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
        <h2>{editId ? 'Edit Stok Obat' : 'Tambah Stok Obat'}</h2>
        <form className="form-grid" onSubmit={handleSubmit}>
          <label>
            Nama obat *
            <input
              required
              value={form.medicineName}
              onChange={(e) =>
                setForm({ ...form, medicineName: e.target.value })
              }
            />
          </label>
          <label>
            Jumlah *
            <input
              type="number"
              min={0}
              required
              value={form.quantity}
              onChange={(e) => setForm({ ...form, quantity: e.target.value })}
            />
          </label>
          <label>
            Satuan *
            <input
              required
              placeholder="tablet, botol, box"
              value={form.unit}
              onChange={(e) => setForm({ ...form, unit: e.target.value })}
            />
          </label>
          <label>
            Batas minimum
            <input
              type="number"
              min={0}
              value={form.minimumQuantity}
              onChange={(e) =>
                setForm({ ...form, minimumQuantity: e.target.value })
              }
            />
          </label>
          {isSuperAdmin && !editId && (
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
            <button type="submit">
              {editId ? 'Simpan Perubahan' : 'Tambah'}
            </button>
            {editId && (
              <button
                type="button"
                className="secondary"
                onClick={() => {
                  setEditId(null);
                  setForm({ ...EMPTY_FORM });
                }}
              >
                Batal
              </button>
            )}
          </div>
        </form>
      </section>

      <section className="panel">
        <div className="panel-header">
          <h2>Daftar Stok</h2>
          <button
            type="button"
            className="secondary"
            onClick={() => void load()}
          >
            Muat ulang
          </button>
        </div>
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Obat</th>
                <th>Stok</th>
                <th>Satuan</th>
                <th>Minimum</th>
                <th>Status</th>
                <th>Aksi</th>
              </tr>
            </thead>
            <tbody>
              {stocks.map((s) => {
                const low = s.quantity <= s.minimumQuantity;
                return (
                  <tr key={s.id}>
                    <td>{s.medicineName}</td>
                    <td>{s.quantity}</td>
                    <td>{s.unit}</td>
                    <td>{s.minimumQuantity}</td>
                    <td>
                      {low ? (
                        <span className="badge warning">⚠ Stok menipis</span>
                      ) : (
                        <span className="badge ok">Aman</span>
                      )}
                    </td>
                    <td className="actions">
                      <button
                        type="button"
                        className="small secondary"
                        onClick={() => void adjust(s.id, -1)}
                        aria-label={`Kurangi ${s.medicineName}`}
                      >
                        −1
                      </button>
                      <button
                        type="button"
                        className="small secondary"
                        onClick={() => void adjust(s.id, 1)}
                        aria-label={`Tambah ${s.medicineName}`}
                      >
                        +1
                      </button>
                      <button
                        type="button"
                        className="small secondary"
                        onClick={() => startEdit(s)}
                      >
                        Edit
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
                );
              })}
              {stocks.length === 0 && (
                <tr>
                  <td colSpan={6}>Belum ada stok obat.</td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
