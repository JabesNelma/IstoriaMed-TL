# IstoriaMed-TL --- Arsitektur Backend & Monorepo (v0.3.0)

> **Cakupan:** restrukturisasi monorepo, backend NestJS + PostgreSQL/Neon +
> Prisma, panel admin web minimum, fondasi sinkronisasi offline-first.
> **Bukan cakupan v0.3.0:** integrasi aplikasi Flutter dengan API, layar
> login/register di APK, offline sync klien gaya WhatsApp, dan penerapan
> admin-only patient registration di UI Flutter (dijadwalkan v0.3.1).

------------------------------------------------------------------------

## 1. Struktur Repo

``` text
/frontend        aplikasi Flutter fase 1 (tidak diubah fungsinya)
/backend         NestJS API + Prisma schema/migration/seed + test
/admin-web       React + Vite admin panel minimum
/docs            dokumentasi (tetap di root repo)
README.md
CHANGELOG.md
```

Seluruh file Flutter dipindahkan dengan `git mv` ke `frontend/` sehingga
riwayat git tetap terjaga. Jalankan perintah Flutter dari folder `frontend/`.

## 2. Stack Backend

| Area | Pilihan |
| --- | --- |
| Runtime | Node.js 22, TypeScript, NestJS 11 |
| Database | PostgreSQL (Neon) melalui Prisma ORM |
| Auth | JWT access + refresh token (rotasi + revoke), bcrypt cost 12 |
| Validasi | `class-validator`/`class-transformer` global `ValidationPipe` (`whitelist`, `forbidNonWhitelisted`) |
| RBAC | `@Roles()` decorator + global `JwtAuthGuard` & `RolesGuard` |
| Scoping | Setiap query admin/staf dibatasi `facilityId` akun |
| Rate limit | `@nestjs/throttler` global + batas lebih ketat di auth |
| Dokumentasi | Swagger/OpenAPI di `/docs` |
| Test | Jest + Supertest dengan PostgreSQL nyata |

### Modul

- `auth`: register publik (`PATIENT` saja), login email/username, refresh,
  logout, `GET /auth/me`.
- `users`: manajemen akun staf + assign/ubah role (SUPER_ADMIN), daftar dokter
  untuk admin/staf.
- `facilities`: CRUD fasilitas (SUPER_ADMIN), baca sesuai scope.
- `patients`: daftar/cari pasien, `me`, stats jumlah pasien, konsultasi hari
  ini, CRUD oleh admin (facility scoped).
- `medical-records`: create append-only oleh DOCTOR/NURSE/MIDWIFE, list/detail
  sesuai role, konsultasi hari ini read-only. Tidak ada endpoint PATCH/DELETE.
- `prescriptions`: baca resep (multi-item dibuat atomik bersama rekam medis).
- `notifications`: daftar notifikasi milik pasien sendiri + tandai selesai.
- `medicine-stocks`: CRUD + adjust stok (admin, facility scoped).
- `doctor-schedules`: CRUD + filter tanggal/jam/kehadiran + penanda hadir
  (admin), baca untuk staf dalam fasilitas.
- `sync`: `POST /sync/pull` dan `POST /sync/push` batch idempotent.
- `health`: `GET /health` publik (cek koneksi database).

## 3. Role & Matriks Akses

Role: `PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`, `HOSPITAL_ADMIN`,
`SUPER_ADMIN`.

| Kapabilitas | PATIENT | DOCTOR/NURSE/MIDWIFE | HOSPITAL_ADMIN | SUPER_ADMIN |
| --- | --- | --- | --- | --- |
| Register publik | buat role PATIENT + profil pasien | - | - | - |
| Baca profil/istoria/notifikasi sendiri | ya | - | - | - |
| Cari/lihat pasien | hanya diri sendiri | fasilitasnya | fasilitasnya | semua |
| Buat/ubah pasien | tidak | tidak | fasilitasnya | semua fasilitas |
| Tulis rekam medis | tidak | ya (NURSE/MIDWIFE hanya S/O) | tidak | tidak |
| Stok obat | tidak | tidak | fasilitasnya | semua |
| Jadwal dokter | lihat sendiri tidak tersedia | baca fasilitas | kelola fasilitasnya | kelola semua |
| Konsultasi hari ini | tidak | tidak | read-only fasilitas | read-only semua |
| Kelola fasilitas/akun staf/role | tidak | tidak | tidak | ya |

Catatan:

- Tidak ada endpoint registrasi publik untuk role staf/admin. Field `role`
  pada body register ditolak oleh validasi `forbidNonWhitelisted`.
- Pemeriksa pada rekam medis selalu diambil dari JWT (bukan input klien).
- NURSE/MIDWIFE ditolak (403) bila mengirim `assessmentDiagnosis`,
  `treatmentPlan`, atau `prescriptions`.
- Semua akses lintas fasilitas ditolak (403).

## 4. Data Model Prisma

Schema lengkap: `backend/prisma/schema.prisma`.

Tabel utama: `Facility`, `User`, `Patient`, `MedicalRecord`, `Prescription`,
`Notification`, `MedicineStock`, `DoctorSchedule`, `RefreshToken`,
`AuditLog`.

- `Patient` boleh terhubung ke `User` (akun pasien hasil register publik) atau
  berdiri sendiri (pasien yang didaftarkan admin tanpa akun login).
- `MedicalRecord` menyimpan snapshot audit: `examinerId`, `examinerName`,
  `examinerRole`, `facilityId`, `facilityName`, `createdAt`.
- `Prescription` multi-item per rekam medis, `reminderTimes` JSON array `HH:mm`.
- `Notification` tipe `MEDICATION`/`CHECKUP`; dibuat otomatis saat rekam medis
  disimpan (kontrol ulang + pengingat obat horizon 7 hari).
- `RefreshToken` menyimpan SHA-256 token refresh + masa berlaku + revoke.
- `AuditLog` mencatat aksi mutasi penting tanpa data medis sensitif.
- Resource utama memiliki `clientId` (unik), `updatedAt`, `deletedAt`
  (soft-delete), dan `syncVersion` untuk fondasi sinkronisasi offline.

## 5. Sinkronisasi Offline-First

### Fields

Resource: `patients`, `medical_records`, `prescriptions`, `notifications`,
`medicine_stocks`, `doctor_schedules`.

- `clientId`: ID unik yang dibuat klien untuk idempotensi.
- `updatedAt`: timestamp server; dipakai sebagai kursor pull.
- `deletedAt`: soft delete untuk pull.
- `syncVersion`: increment setiap mutasi.

### `POST /sync/pull`

Body: `{ resource?: SyncResource, since?: ISO8601, facilityId?: uuid }`.

- Mengembalikan `{ serverTime, changes: { [resource]: row[] } }` untuk record
  dengan `updatedAt > since` (termasuk yang sudah di-soft-delete).
- Tanpa `resource`, mengembalikan seluruh resource yang boleh diakses role.
- Scope:
  - `PATIENT`: hanya profil pasien sendiri, rekam medis, resep, notifikasi
    miliknya.
  - `DOCTOR/NURSE/MIDWIFE/HOSPITAL_ADMIN`: hanya data fasilitasnya.
  - `SUPER_ADMIN`: semua atau filter `facilityId`.
- Resource di luar izin role ditolak (403).

### `POST /sync/push`

Body: `{ changes: [{ resource, clientId, operation, data, updatedAt }] }`
(maks 100 perubahan per batch, dijalankan dalam satu transaksi).

- **Idempotent:** bila `clientId` sudah ada dan `updatedAt` masuk <= `updatedAt`
  server (atau tidak dikirim), hasilnya `skipped` tanpa perubahan.
- **Last-write-wins:** update diterapkan bila `updatedAt` masuk lebih baru.
- **Append-only:** `medical_records` dan `prescriptions` tidak boleh update
  atau delete (403). Duplikat create dengan `clientId` sama menjadi `skipped`.
- **Keamanan fasilitas:** `clientId` milik fasilitas lain ditolak (403) dan
  seluruh batch di-rollback bila ada satu perubahan ilegal.
- **Peran:**
  - `patients`: hanya admin (`HOSPITAL_ADMIN`/`SUPER_ADMIN`).
  - `medical_records`: hanya tenaga medis (create).
  - `prescriptions`: hanya `DOCTOR` (create).
  - `notifications`: hanya `PATIENT` untuk miliknya.
  - `medicine_stocks`, `doctor_schedules`: hanya admin, facility scoped.
- Respon: `{ serverTime, results: [{ resource, clientId, status, serverId?, syncVersion? }] }`
  dengan status `created | updated | deleted | skipped`.

Integrasi klien Flutter (schema lokal, antrean outbox, konflik, auth token,
UI register/login, admin-only patient registration di APK) **belum
diimplementasikan di v0.3.0** dan menjadi lingkup v0.3.1.

## 6. Menjalankan Backend

### 6.1 Konfigurasi environment

Salin `backend/.env.example` menjadi `backend/.env` (jangan commit). Variabel
penting:

- `DATABASE_URL`: connection string Neon PostgreSQL, misalnya
  `postgresql://USER:PASSWORD@ep-xxx.region.aws.neon.tech/istoriamed?sslmode=require`
  (gunakan pooled/direct URL sesuai kebutuhan Prisma; `sslmode=require` wajib
  untuk Neon).
- `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`: string acak panjang berbeda.
- `JWT_ACCESS_EXPIRES_IN` (default `15m`), `JWT_REFRESH_EXPIRES_IN`
  (default `7d`).
- `CORS_ORIGINS`: origin admin web, dipisah koma.
- `SUPER_ADMIN_EMAIL`, `SUPER_ADMIN_USERNAME`, `SUPER_ADMIN_PASSWORD`,
  `SUPER_ADMIN_NAME`: dipakai seed (tidak di-hardcode di kode).
- `SEED_DEV_STAFF=true` + `SEED_DEV_STAFF_PASSWORD` (opsional, hanya
  development): membuat fasilitas demo + akun `HOSPITAL_ADMIN`, `DOCTOR`,
  `NURSE`, `MIDWIFE`.

**Kredensial Neon:** repo ini tidak menyimpan kredensial Neon/DATABASE_URL.
Jika environment belum menyediakan `DATABASE_URL`/`TEST_DATABASE_URL`, siapkan
sendiri proyek Neon lalu isi `backend/.env`; untuk verifikasi lokal gunakan
PostgreSQL Docker seperti di bawah.

### 6.2 Perintah

``` bash
cd backend
npm install
npm run prisma:generate
npm run prisma:migrate
npm run prisma:seed
npm run start:dev
```

- Swagger: `http://localhost:3000/docs`
- Health: `http://localhost:3000/health`

### 6.3 PostgreSQL lokal via Docker

``` bash
docker run -d --name istoriamed-pg \
  -e POSTGRES_USER=istoriamed -e POSTGRES_PASSWORD=istoriamed \
  -e POSTGRES_DB=istoriamed -p 54323:5432 postgres:16-alpine
# DATABASE_URL=postgresql://istoriamed:istoriamed@localhost:54323/istoriamed?schema=public
```

### 6.4 Test backend

Test memakai PostgreSQL nyata dan menjalankan `prisma db push` ke database test.

``` bash
# database test harus sudah ada, contoh:
docker exec istoriamed-pg psql -U istoriamed -c "CREATE DATABASE istoriamed_test;"
cd backend
npm test
```

Default `TEST_DATABASE_URL` (bila tidak di-set) adalah
`postgresql://istoriamed:istoriamed@localhost:54323/istoriamed_test?schema=public`.
Untuk Neon, gunakan branch/database test terpisah lewat `TEST_DATABASE_URL`.

## 7. Menjalankan Admin Web

``` bash
cd admin-web
cp .env.example .env   # VITE_API_URL=http://localhost:3000
npm install
npm run dev            # http://localhost:5173
npm run build
npm run lint
```

Halaman minimum:

- Login admin (`HOSPITAL_ADMIN`/`SUPER_ADMIN`).
- Dashboard: jumlah pasien + jumlah konsultasi hari ini.
- Pasien: cari, daftar, tambah pasien (SUPER_ADMIN memilih fasilitas).
- Konsultasi Hari Ini: read-only tanpa edit/hapus.
- Stok Obat: tambah, edit, adjust ±, hapus, indikator "Stok menipis".
- Jadwal Dokter: tambah, filter tanggal/jam/kehadiran, tandai hadir, hapus.
- Pengguna & Role (khusus `SUPER_ADMIN`): buat akun staf, assign/ubah role dan
  fasilitas.

## 8. Menjalankan Flutter

``` bash
cd frontend
flutter pub get
dart format .
flutter analyze
flutter test
```

Aplikasi Flutter v0.2.0 masih local-only (SQLite) dan belum memanggil backend.

## 9. Status Integrasi v0.3.0 vs v0.3.1

| Item | v0.3.0 (selesai di milestone ini) | v0.3.1 (belum) |
| --- | --- | --- |
| Struktur monorepo `frontend/` | ya | - |
| Backend NestJS + Prisma + PostgreSQL/Neon | ya | - |
| Auth register publik PATIENT, login, refresh, `/auth/me` | ya (API) | layar & penyimpanan token di Flutter |
| RBAC + facility scoping | ya (API) | penyesuaian UI role Flutter |
| Admin-only patient registration di backend | ya (API) | penerapan di APK / alur admin |
| Endpoint patients/records/prescriptions/notifications/stocks/schedules | ya | koneksi dari Flutter |
| Fondasi sync push/pull + fields sync | ya (API) | klien offline-first WhatsApp-style di Flutter |
| Admin web minimum | ya | peningkatan UI/UX bila perlu |
| Integrasi Flutter dengan API | belum | ya |

## 10. Catatan Keamanan

- Password di-hash bcrypt cost 12; tidak pernah dikembalikan API.
- Refresh token dirotasi setiap refresh dan hash-nya disimpan; logout mencabut.
- JWT secret wajib diganti di environment nyata.
- `CORS_ORIGINS` dibatasi ke origin admin web.
- Rate limit global + auth; pertimbangkan rate limit terdistribusi (Redis) saat
  skala produksi.
- Rekam medis append-only di API dan tidak memiliki route update/delete.
- Backend belum mencakup enkripsi kolom, backup, notifikasi push jarak jauh,
  verifikasi lisensi medis, atau pemenuhan regulasi klinis produksi.
