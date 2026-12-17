# IstoriaMed-TL --- Arsitektur Backend & Monorepo (v0.3.2)

> **Cakupan v0.3.0:** restrukturisasi monorepo, backend NestJS +
> PostgreSQL/Neon + Prisma, panel admin web minimum, fondasi sinkronisasi
> offline-first.
> **Cakupan v0.3.1:** integrasi aplikasi Flutter dengan API (auth
> login/register publik/logout, `/auth/me`, token aman), admin-only patient
> registration di APK, statistik pasien `/patients/stats`, dan sinkronisasi
> offline-first gaya WhatsApp (outbox SQLite, push/pull, indikator status).
> **Cakupan v0.3.2:** deployment produksi ke PostgreSQL Neon, VPS (systemd),
> Cloudflare Quick Tunnel HTTPS, dan admin web Vercel production; seed data
> awal nyata tanpa label DEMO; verifikasi E2E melalui URL publik.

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
`medicine_stocks`, `doctor_schedules`, dan `users` (read-only pull untuk
daftar staf/tenaga medis fasilitas; field `passwordHash` tidak pernah
dikembalikan).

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
- Resource `users` tidak tersedia untuk `PATIENT` (403), dan push `users`
  ditolak karena akun staf dikelola server.
- Resource di luar izin role ditolak (403).

### `POST /sync/push`

Body: `{ changes: [{ resource, clientId, operation, data, updatedAt, serverId? }] }`
(maks 100 perubahan per batch, dijalankan dalam satu transaksi). `serverId`
opsional dipakai untuk baris yang dibuat lewat REST (tanpa `clientId`) agar
update dari klien tidak membuat duplikat.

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

### Klien Flutter v0.3.1

- **Auth & token:** `ApiClient` memanggil `/auth/login`,
  `/auth/register`, `/auth/refresh`, `/auth/logout`, `/auth/me`. Token
  access/refresh disimpan via `flutter_secure_storage`; `AuthController`
  menyimpan sesi terakhir di `app_settings`, sehingga aplikasi tetap dapat
  dibuka offline setelah pernah login lalu memvalidasi ulang saat online.
- **Role:** `PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`, `HOSPITAL_ADMIN`,
  `SUPER_ADMIN` dipetakan ke role UI Flutter (`patient`, `doctor`, `nurse`,
  `midwife`, `admin`); `SUPER_ADMIN` memakai shell admin dan role server
  tersimpan di sesi. Register publik APK hanya membuat pasien; form
  pendaftaran pasien hanya tersedia di shell admin.
- **Offline-first:** semua penulisan lokal masuk SQLite + tabel
  `sync_outbox` dalam transaksi yang sama. `SyncService` mendorong outbox per
  resource secara batch idempotent (`clientId`), menarik perubahan
  inkremental `POST /sync/pull` sejak cursor `updatedAt`, menerapkan
  tombstone `deletedAt`, dan menolak update/delete rekam medis/resep.
  Sinkronisasi otomatis dipicu setelah tulis lokal, saat app start/resume
  (online), dan lewat tombol sinkronisasi manual di AppBar.
- **Indikator status:** ikon jam = `pending`, centang dua biru = `synced`,
  ikon error + keterangan = `failed`, ditampilkan pada daftar Istoria,
  notifikasi, pasien admin, stok obat, dan jadwal dokter.
- **Konfigurasi:** `--dart-define=API_BASE_URL=...` (default emulator
  `http://10.0.2.2:3000`; HP fisik pakai IP LAN server) dan
  `--dart-define=DEMO_MODE=true` hanya untuk build demo/test role picker
  lokal. Default produksi memakai autentikasi backend.

## 6. Menjalankan Backend

### 6.1 Konfigurasi environment

Salin `backend/.env.example` menjadi `backend/.env` (jangan commit). Variabel
penting:

- `DATABASE_URL`: connection string Neon PostgreSQL, misalnya
  `postgresql://USER:PASSWORD@ep-xxx.region.aws.neon.tech/istoriamed?sslmode=require`
  (gunakan pooled/direct URL sesuai kebutuhan Prisma; `sslmode=require` wajib
  untuk Neon). **Jangan sertakan `channel_binding=require`**: Prisma 6 dapat
  gagal `P1001` dengan parameter tersebut.
- `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`: string acak panjang berbeda.
- `JWT_ACCESS_EXPIRES_IN` (default `15m`), `JWT_REFRESH_EXPIRES_IN`
  (default `7d`).
- `CORS_ORIGINS`: origin admin web, dipisah koma.
- `SUPER_ADMIN_EMAIL`, `SUPER_ADMIN_USERNAME`, `SUPER_ADMIN_PASSWORD`,
  `SUPER_ADMIN_NAME`: dipakai seed (tidak di-hardcode di kode).
- `SEED_STAFF=true` + `SEED_STAFF_PASSWORD` (opsional): membuat fasilitas
  rumah sakit dan akun `HOSPITAL_ADMIN`, `DOCTOR`, `NURSE`, `MIDWIFE` dengan
  nama/email/username default nyata (bukan DEMO), dapat dioverride lewat
  `SEED_FACILITY_*`, `SEED_ADMIN_*`, `SEED_DOCTOR_*`, `SEED_NURSE_*`,
  `SEED_MIDWIFE_*`. Nama lama `SEED_DEV_STAFF`/`SEED_DEV_FACILITY_*`/
  `SEED_DEV_STAFF_PASSWORD` tetap didukung sebagai fallback kompatibilitas.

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

## 8. Menjalankan Flutter (v0.3.1)

``` bash
cd frontend
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

### 8.1 Menghubungkan ke backend

- **Emulator Android:** default `API_BASE_URL=http://10.0.2.2:3000` sudah
  mengarah ke `localhost` mesin developer.
- **HP fisik di jaringan LAN:** pastikan backend mendengarkan di `0.0.0.0`
  dan HP satu Wi-Fi; build dengan IP LAN, misalnya:

``` bash
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:3000
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000
```

- **Demo/test role picker lokal:** `--dart-define=DEMO_MODE=true`. Tanpa flag
  ini, halaman awal adalah autentikasi backend (Welcome/Login/Register).
- **Produksi (v0.3.2):** arahkan APK ke URL HTTPS publik backend tanpa
  hardcode di source:

``` bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://chambers-magic-ali-vault.trycloudflare.com
```

- Android Manifest meminta izin `INTERNET` dan mengizinkan cleartext HTTP
  untuk pengembangan LAN; backend produksi memakai HTTPS Cloudflare sehingga
  tidak membutuhkan cleartext. Gunakan HTTPS di produksi.
- Login akun staf/admin memakai akun hasil seed backend
  (`SUPER_ADMIN_*` atau `SEED_STAFF=true`). Register publik APK selalu
  membuat role `PATIENT` + profil pasien.

### 8.2 Alur testing

``` bash
# Frontend (unit/widget/integration SQLite + mock backend)
cd frontend
flutter test
# Backend (PostgreSQL nyata; default localhost:54323 database istoriamed_test)
cd ../backend
npm run build
npm test
# Admin web
cd ../admin-web
npm run lint
npm run build
```

## 9. Status Integrasi v0.3.0 vs v0.3.1

| Item | v0.3.0 | v0.3.1 |
| --- | --- | --- |
| Struktur monorepo `frontend/` | ya | ya |
| Backend NestJS + Prisma + PostgreSQL/Neon | ya | ya |
| Auth register publik PATIENT, login, refresh, `/auth/me` | ya (API) | ya (API + Flutter secure token, auth gate, logout) |
| RBAC + facility scoping | ya (API) | ya (UI RolePolicy admin-only patient registration) |
| Admin-only patient registration | ya (API) | ya (APK: form hanya di shell admin) |
| Endpoint patients/records/prescriptions/notifications/stocks/schedules | ya | koneksi + cache lokal Flutter |
| Sync push/pull + fields sync | ya (API) | ya (outbox lokal, cursor, tombstone, indikator WhatsApp-style) |
| Admin web minimum | ya | ya |
| Integrasi Flutter dengan API | belum | ya |

## 10. Deployment Produksi (v0.3.2)

### 10.1 Topologi

| Komponen | Detail |
| --- | --- |
| Neon PostgreSQL | project Neon existing; migration `20261217071835_init` applied; seed dijalankan |
| VPS | `root@189.31.38.196` (Ubuntu 24.04), Node.js 22.24.0, `cloudflared` 2026.12.1 |
| Backend path | `/opt/istoriamed/backend` (owner user system `istoriamed`, `.env` mode `600`) |
| Backend service | systemd `istoriamed-backend.service`, `node dist/main.js`, listen `0.0.0.0:3000` |
| Tunnel service | systemd `cloudflared-istoriamed.service`, Quick Tunnel ke `http://127.0.0.1:3000` |
| URL publik API | `https://chambers-magic-ali-vault.trycloudflare.com` |
| Admin web | Vercel production `https://istoriamed-tl-admin-web.vercel.app`; env production `VITE_API_URL` = URL publik API; `admin-web/vercel.json` SPA rewrite |
| CORS | `CORS_ORIGINS` production = origin Vercel admin web (+ localhost dev) |

### 10.2 Langkah deploy backend (VPS)

``` bash
rsync -az --exclude node_modules --exclude dist --exclude coverage --exclude .env \
  backend/ root@189.31.38.196:/opt/istoriamed/backend/
scp backend/.env root@189.31.38.196:/opt/istoriamed/backend/.env
ssh root@189.31.38.196
chmod 600 /opt/istoriamed/backend/.env
cd /opt/istoriamed/backend
npm ci && npx prisma generate && npm run build && npx prisma migrate deploy
systemctl daemon-reload && systemctl enable --now istoriamed-backend
curl -sS http://127.0.0.1:3000/health
```

Service memakai `EnvironmentFile=/opt/istoriamed/backend/.env`, user
`istoriamed`, `Restart=always`, dan proteksi systemd dasar
(`NoNewPrivileges`, `PrivateTmp`, `ProtectSystem=full`, `ProtectHome`).

### 10.3 Cloudflare Tunnel

Quick Tunnel gratis (tanpa akun Cloudflare) dijalankan persisten:

``` bash
cloudflared tunnel --no-autoupdate --protocol http2 --url http://127.0.0.1:3000
```

URL Quick Tunnel diambil dari journal service dan **dapat berubah saat
service restart**. Untuk URL permanen, gunakan akun Cloudflare:

``` bash
cloudflared tunnel login
cloudflared tunnel create istoriamed-api
cloudflared tunnel route dns istoriamed-api api.istoriamed.example
# /etc/cloudflared/config.yml: tunnel + credentials-file + ingress ke http://127.0.0.1:3000
cloudflared tunnel --config /etc/cloudflared/config.yml run istoriamed-api
```

### 10.4 Admin web (Vercel)

``` bash
cd admin-web
vercel link --yes --project istoriamed-tl-admin-web
vercel env add VITE_API_URL production \
  --value https://chambers-magic-ali-vault.trycloudflare.com --force
vercel --prod --yes
```

`admin-web/vercel.json` me-rewrite `/login`, `/patients`, dll. ke
`index.html`. Jika URL tunnel berubah, perbarui env Vercel, redeploy, dan
perbarui `CORS_ORIGINS` backend lalu restart service backend.

### 10.5 Verifikasi E2E publik (v0.3.2)

- `GET /health` → `{"status":"ok","database":"up"}` (database Neon).
- `GET /docs` dan `/docs-json` → 200.
- Register publik pasien → role `PATIENT`, login, `GET /auth/me`, sync pull.
- Login `HOSPITAL_ADMIN` → `GET /patients/stats`, `POST /patients`,
  sync pull/push idempotent (batch + `clientId`).
- Login `SUPER_ADMIN` → role `SUPER_ADMIN`.
- Admin web Vercel: login `adminrs`, dashboard menampilkan jumlah pasien dan
  konsultasi hari ini, navigasi `/patients` menampilkan pasien, 0 console
  error/network error (favicon SVG + SPA rewrite sudah diperbaiki).

## 11. Catatan Keamanan

- Password di-hash bcrypt cost 12; tidak pernah dikembalikan API.
- Refresh token dirotasi setiap refresh dan hash-nya disimpan; logout mencabut.
- JWT secret wajib diganti di environment nyata.
- `CORS_ORIGINS` dibatasi ke origin admin web produksi (+ localhost dev).
- File `.env` produksi berada di VPS `/opt/istoriamed/backend/.env` mode `600`
  dan tidak pernah di-commit; secret Neon/JWT/seed tidak ditulis di docs.
- Rate limit global + auth; pertimbangkan rate limit terdistribusi (Redis) saat
  skala produksi.
- Rekam medis append-only di API dan tidak memiliki route update/delete.
- Backend belum mencakup enkripsi kolom, backup, notifikasi push jarak jauh,
  verifikasi lisensi medis, atau pemenuhan regulasi klinis produksi.
