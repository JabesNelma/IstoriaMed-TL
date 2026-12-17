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
> `--dart-define=DEMO_MODE=true`.
>
> **v0.3.2 (deployment produksi):** backend sudah terhubung ke **PostgreSQL
> Neon**, berjalan di VPS dengan systemd dan diekspos lewat **Cloudflare
> Tunnel** HTTPS, sedangkan admin web berjalan di **Vercel**. URL dan runbook
> ada di bagian [Deployment Produksi](#deployment-produksi-v032).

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
`SEED_STAFF=true`; fallback `SEED_DEV_STAFF=true` tetap didukung). Register
publik di APK hanya membuat role `PATIENT` + profil pasien; form pendaftaran
pasien baru hanya ada di shell admin.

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

## Deployment Produksi (v0.3.2)

| Komponen | Lokasi / URL |
| --- | --- |
| Database | PostgreSQL **Neon** (connection string `DATABASE_URL` di `backend/.env`, tidak di-commit) |
| Backend API | VPS `189.31.38.196`, `/opt/istoriamed/backend`, systemd `istoriamed-backend.service` (listen `0.0.0.0:3000`) |
| URL publik API | `https://chambers-magic-ali-vault.trycloudflare.com` (Cloudflare Quick Tunnel via systemd `cloudflared-istoriamed.service`) |
| Swagger | `https://chambers-magic-ali-vault.trycloudflare.com/docs` |
| Admin web | Vercel production: `https://istoriamed-tl-admin-web.vercel.app` (`VITE_API_URL` production di-set ke URL publik API) |
| Health check | `GET /health` → `{"status":"ok","database":"up"}` (cek koneksi Neon) |

Catatan operasional:

- **Cloudflare Tunnel:** environment ini tidak memiliki kredensial akun
  Cloudflare, sehingga dipakai **Quick Tunnel** gratis (`trycloudflare.com`)
  yang berjalan persisten lewat systemd. URL Quick Tunnel dapat berubah bila
  service `cloudflared-istoriamed` di-restart; setelah berubah, perbarui
  `VITE_API_URL` di Vercel lalu redeploy admin web dan perbarui
  `CORS_ORIGINS` di `/opt/istoriamed/backend/.env` lalu restart backend.
- **Permanent tunnel (disarankan):** dengan akun Cloudflare, jalankan
  `cloudflared tunnel login`, `cloudflared tunnel create istoriamed-api`,
  arahkan DNS subdomain ke tunnel (`cloudflared tunnel route dns ...`), buat
  `/etc/cloudflared/config.yml` dengan `tunnel`/`credentials-file`/`ingress`
  ke `http://127.0.0.1:3000`, lalu ganti `ExecStart` service
  `cloudflared-istoriamed` menjadi `cloudflared tunnel --config
  /etc/cloudflared/config.yml run istoriamed-api`. URL menjadi permanen dan
  tidak berubah saat restart.
- **Neon + Prisma:** gunakan URL Neon tanpa parameter `channel_binding=require`
  (Prisma 6 dapat gagal `P1001` dengan parameter tersebut); `sslmode=require`
  tetap wajib. Jalankan `npm run prisma:migrate` dan `npm run prisma:seed`
  dengan `backend/.env` yang benar.
- **Seed v0.3.2:** tidak ada label DEMO. Seed membuat fasilitas
  `Hospital Nasional Guido Valadares` (`HNGV`) dan akun staf nyata
  (`admin.rs@istoriamed.tl` / `adminrs` sebagai `HOSPITAL_ADMIN`,
  `doctor@istoriamed.tl` / `doctor` sebagai `DOCTOR`, `nurse@istoriamed.tl` /
  `nurse` sebagai `NURSE`, `midwife@istoriamed.tl` / `midwife` sebagai
  `MIDWIFE`) plus super admin dari `SUPER_ADMIN_*`. Password tidak ditulis di
  repo; lihat `backend/.env` (`SEED_STAFF_PASSWORD` / `SUPER_ADMIN_PASSWORD`).
- **CORS:** `CORS_ORIGINS` di backend production mengizinkan
  `https://istoriamed-tl-admin-web.vercel.app` (plus localhost untuk dev).
- **Admin web SPA:** `admin-web/vercel.json` me-rewrite semua route ke
  `index.html` agar refresh/direct link seperti `/login` dan `/patients` tidak
  404; favicon SVG disediakan agar tidak ada console error.
- **Jangan commit `backend/.env`** atau secret apa pun. Di VPS, file env
  disimpan di `/opt/istoriamed/backend/.env` dengan mode `600`.

Build APK Flutter ke backend publik (HTTPS, tanpa hardcode di source):

```bash
cd frontend
flutter build apk --release \
  --dart-define=API_BASE_URL=https://chambers-magic-ali-vault.trycloudflare.com
# untuk debug:
flutter build apk --debug \
  --dart-define=API_BASE_URL=https://chambers-magic-ali-vault.trycloudflare.com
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
- [docs/ROADMAP.md](docs/ROADMAP.md) — Roadmap versi (`v0.0.1`–`v0.3.2`)
- [docs/SCHEMA.md](docs/SCHEMA.md) — Schema SQLite lokal + pemetaan schema backend
- [docs/BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md) — Arsitektur backend, Neon, cara menjalankan, sync
- [docs/releases/v0.3.0.md](docs/releases/v0.3.0.md) — Release note v0.3.0
- [docs/releases/v0.3.1.md](docs/releases/v0.3.1.md) — Release note v0.3.1 (integrasi Flutter + sync)
- [docs/releases/v0.3.2.md](docs/releases/v0.3.2.md) — Release note v0.3.2 (deployment produksi Neon/VPS/Cloudflare/Vercel)
- [docs/PHASE1_ACCEPTANCE_MATRIX.md](docs/PHASE1_ACCEPTANCE_MATRIX.md)
- [docs/SECURITY_LIMITS.md](docs/SECURITY_LIMITS.md)
- [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md)
- [CHANGELOG.md](CHANGELOG.md)
