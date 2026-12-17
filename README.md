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

> **Status:** backend + panel admin web adalah fondasi v0.3.0. Aplikasi
> Flutter di `frontend/` masih berjalan offline-first dengan SQLite lokal dan
> **belum** terhubung ke API/autentikasi/sinkronisasi; integrasi Flutter +
> register/login + offline sync (gaya WhatsApp) direncanakan pada **v0.3.1**.
> Data demo bersifat fiktif dan sistem belum production-ready.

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

Target platform Android; aplikasi tetap dapat berjalan tanpa internet karena
seluruh data fase 1 tersimpan di SQLite lokal (`sqflite`).

## Menjalankan Backend (NestJS + PostgreSQL/Neon)

Prasyarat: Node.js 22+, database PostgreSQL (Neon atau PostgreSQL lokal/Docker).

```bash
cd backend
cp .env.example .env          # isi DATABASE_URL, JWT secret, kredensial seed
npm install
npm run prisma:generate
npm run prisma:migrate        # prisma migrate deploy
npm run prisma:seed           # seed SUPER_ADMIN dari env (opsional dev staff)
npm run start:dev             # http://localhost:3000
```

- Health check: `GET http://localhost:3000/health`
- Swagger/OpenAPI: `http://localhost:3000/docs`
- Jangan pernah commit `backend/.env` atau kredensial Neon asli.

Contoh PostgreSQL lokal via Docker untuk pengembangan/verifikasi:

```bash
docker run -d --name istoriamed-pg \
  -e POSTGRES_USER=istoriamed -e POSTGRES_PASSWORD=istoriamed \
  -e POSTGRES_DB=istoriamed -p 54323:5432 postgres:16-alpine
# DATABASE_URL=postgresql://istoriamed:istoriamed@localhost:54323/istoriamed?schema=public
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
- [docs/PHASE1_ACCEPTANCE_MATRIX.md](docs/PHASE1_ACCEPTANCE_MATRIX.md)
- [docs/SECURITY_LIMITS.md](docs/SECURITY_LIMITS.md)
- [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md)
- [CHANGELOG.md](CHANGELOG.md)
