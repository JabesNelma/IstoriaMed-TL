# IstoriaMed-TL

IstoriaMed-TL adalah sistem Rekam Medis Elektronik (RME/EMR) untuk pasien,
tenaga medis, dan fasilitas kesehatan di Timor-Leste. Repo ini kini merupakan
monorepo:

```
frontend/     Aplikasi Flutter Android offline-first (SQLite lokal) — Fase 1
backend/      API NestJS + PostgreSQL/Neon + Prisma — mulai v0.3.0
admin-web/    Panel admin web React + Vite — mulai v0.3.0
docs/         PRD, ROADMAP, SCHEMA, arsitektur backend, catatan rilis
```

> **Status:** mulai **v0.3.1**, aplikasi Flutter di `frontend/` terhubung ke
> backend NestJS: halaman awal adalah autentikasi nyata (login/register publik
> pasien/logout), token aman lewat `flutter_secure_storage`, pendaftaran pasien
> hanya untuk admin, `GET /auth/me`, `/patients/stats`, dan sinkronisasi
> offline-first gaya WhatsApp (outbox SQLite, push/pull inkremental, tombstone,
> indikator jam/centang dua biru/error). Build demo role picker hanya lewat
> `--dart-define=DEMO_MODE=true`. Data demo bersifat fiktif dan sistem belum
> production-ready.

## Struktur Proyek

```
frontend/
  lib/            # app, core, data (SQLite), features, l10n
  test/           # unit, widget, integration
  android/        # proyek Android
  pubspec.yaml
backend/
  prisma/         # schema.prisma, migration, seed.ts
  src/            # NestJS modules: auth, users, facilities, patients,
                  # medical-records, prescriptions, notifications,
                  # medicine-stocks, doctor-schedules, sync, health
  test/           # Jest + Supertest (auth, RBAC, operasional, sync)
admin-web/
  src/            # React + Vite admin panel (login, dashboard, pasien, dll.)
docs/
  PRD.md
  ROADMAP.md
  SCHEMA.md
  BACKEND_ARCHITECTURE.md
  releases/v0.3.0.md
  releases/v0.3.1.md
  ...
```

## Menjalankan Frontend (Flutter)

```bash
cd frontend
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

Target platform Android. Aplikasi memakai autentikasi backend secara default;
data tetap ditulis ke SQLite lokal + outbox sehingga tetap bisa dibuka dan
menyimpan perubahan saat offline, lalu tersinkron saat online.

### API_BASE_URL untuk emulator dan HP fisik

- Emulator Android: default sudah `http://10.0.2.2:3000` (localhost mesin
  developer).
- HP fisik di Wi-Fi yang sama dengan server backend: cari IP LAN mesin
  (mis. `192.168.1.10`), pastikan backend listen di `0.0.0.0:3000`, lalu build:

```bash
cd frontend
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:3000
```

- Android Manifest sudah meminta `INTERNET` dan mengizinkan HTTP cleartext
  untuk pengembangan LAN (gunakan HTTPS di produksi).
- Mode demo role picker lokal khusus test/build demo:
  `flutter run --dart-define=DEMO_MODE=true`.

Login akun admin/staf memakai akun seed backend (`SUPER_ADMIN_*` atau
`SEED_DEV_STAFF=true`). Register publik di APK hanya membuat role `PATIENT` +
profil pasien; form pendaftaran pasien baru hanya ada di shell admin.

### Alur testing

```bash
cd frontend && flutter test
cd ../backend && npm run build && npm test
cd ../admin-web && npm run lint && npm run build
```

## Menjalankan Backend (NestJS + PostgreSQL/Neon)

Prasyarat: Node.js 22+, database PostgreSQL (Neon cloud atau PostgreSQL
lokal/Docker).

```bash
cd backend
cp .env.example .env          # isi DATABASE_URL, JWT secret, kredensial seed
npm install
npm run prisma:generate
npm run prisma:migrate        # prisma migrate deploy
npm run prisma:seed           # seed SUPER_ADMIN dari env (opsional dev staff)
npm run start:dev             # http://localhost:3000
```

- **Neon:** isi `DATABASE_URL` dengan connection string Neon
  (`postgresql://USER:PASSWORD@ep-xxx.region.aws.neon.tech/istoriamed?sslmode=require`)
  dan `TEST_DATABASE_URL` dengan branch/database test terpisah bila menjalankan
  test. Tidak ada kredensial Neon yang disimpan di repo.
- **PostgreSQL lokal via Docker:** contoh di bawah; gunakan URL lokal untuk
  `DATABASE_URL`/`TEST_DATABASE_URL`.
- Health check: `GET http://localhost:3000/health`
- Swagger/OpenAPI: `http://localhost:3000/docs`
- Jangan pernah commit `backend/.env` atau kredensial Neon asli.

Contoh PostgreSQL lokal via Docker untuk pengembangan/verifikasi:

```bash
docker run -d --name istoriamed-pg \
  -e POSTGRES_USER=istoriamed -e POSTGRES_PASSWORD=istoriamed \
  -e POSTGRES_DB=istoriamed -p 54323:5432 postgres:16-alpine
# DATABASE_URL=postgresql://istoriamed:istoriamed@localhost:54323/istoriamed?schema=public
# TEST_DATABASE_URL=postgresql://istoriamed:istoriamed@localhost:54323/istoriamed_test?schema=public
```

Detail arsitektur, env Neon, RBAC, sync, dan testing ada di
[docs/BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md).

### Test Backend

```bash
cd backend
# TEST_DATABASE_URL opsional; default memakai DB PostgreSQL lokal port 54323
# (database istoriamed_test harus tersedia)
npm test
```

## Menjalankan Admin Web

```bash
cd admin-web
cp .env.example .env          # VITE_API_URL=http://localhost:3000
npm install
npm run dev                   # http://localhost:5173
npm run build
npm run lint
```

Fitur minimum: login admin, dashboard jumlah pasien, daftar + tambah pasien,
konsultasi hari ini read-only, stok obat (CRUD + adjust + indikator menipis),
jadwal & kehadiran dokter, dan daftar pengguna + assign/ubah role (khusus
`SUPER_ADMIN`).

## Role & Keamanan

- Role backend: `PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`, `HOSPITAL_ADMIN`,
  `SUPER_ADMIN`.
- Registrasi publik (APK) hanya membuat `PATIENT` + profil pasien.
- Pendaftaran pasien baru lewat panel admin hanya untuk
  `HOSPITAL_ADMIN`/`SUPER_ADMIN`.
- `HOSPITAL_ADMIN` dibatasi ke fasilitasnya; `SUPER_ADMIN` mengelola fasilitas,
  admin RS, tenaga medis, dan perubahan role.
- Rekam medis bersifat append-only (tidak ada update/delete). Metadata audit
  diambil dari akun pemeriksa terautentikasi.
- Database backend memakai PostgreSQL/Neon melalui Prisma. Jangan menyimpan
  kredensial di repo; gunakan environment.

## Dokumentasi

- [docs/PRD.md](docs/PRD.md) — Product Requirements Document (Fase 1 + Fase 2)
- [docs/ROADMAP.md](docs/ROADMAP.md) — Roadmap versi (`v0.0.1`–`v0.3.1`)
- [docs/SCHEMA.md](docs/SCHEMA.md) — Schema SQLite lokal + pemetaan schema backend
- [docs/BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md) — Arsitektur backend, Neon, cara menjalankan, sync
- [docs/releases/v0.3.0.md](docs/releases/v0.3.0.md) — Release note v0.3.0
- [docs/releases/v0.3.1.md](docs/releases/v0.3.1.md) — Release note v0.3.1 (integrasi Flutter + sync)
- [docs/PHASE1_ACCEPTANCE_MATRIX.md](docs/PHASE1_ACCEPTANCE_MATRIX.md)
- [docs/SECURITY_LIMITS.md](docs/SECURITY_LIMITS.md)
- [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md)
- [CHANGELOG.md](CHANGELOG.md)
