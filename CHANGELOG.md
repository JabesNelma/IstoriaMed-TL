# Changelog

Semua perubahan penting pada IstoriaMed-TL dicatat di file ini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/) dan
versi mengikuti Semantic Versioning.

## [0.3.2] - 2026-12-17

### Added
- **Deployment produksi backend:** NestJS berjalan persisten di VPS
  `189.31.38.196` (`/opt/istoriamed/backend`, systemd
  `istoriamed-backend.service`, listen `0.0.0.0:3000`) dan terhubung ke
  PostgreSQL Neon dengan migration + seed data awal nyata.
- **Seed data awal non-DEMO:** seed modular membuat fasilitas
  `Hospital Nasional Guido Valadares` (`HNGV`) dan akun `SUPER_ADMIN`,
  `HOSPITAL_ADMIN`, `DOCTOR`, `NURSE`, `MIDWIFE` dengan nama/email/username
  nyata yang dapat dioverride lewat env; flag/label DEMO dihapus dari
  data awal; `backend/.env.example` diperbarui.
- **Cloudflare Tunnel HTTPS publik:** `cloudflared` dipasang dan dijalankan
  sebagai systemd `cloudflared-istoriamed.service` (Quick Tunnel gratis
  `https://chambers-magic-ali-vault.trycloudflare.com`); `/health` dan
  `/docs` dapat diakses publik; panduan named tunnel permanen
  didokumentasikan.
- **Admin web Vercel production:**
  `https://istoriamed-tl-admin-web.vercel.app` dengan env production
  `VITE_API_URL` mengarah ke API publik Cloudflare, CORS backend diizinkan,
  `vercel.json` SPA rewrite (direct route `/login`, `/patients` tidak 404),
  dan `favicon.svg` untuk menghilangkan console error 404.
- **Dokumentasi deployment:** `README.md`, `docs/BACKEND_ARCHITECTURE.md`,
  `docs/releases/v0.3.2.md`, entri `v0.3.2` di `docs/ROADMAP.md`, serta
  panduan build APK dengan `--dart-define=API_BASE_URL=<URL publik HTTPS>`.

### Changed
- Normalisasi `.env` deployment/Neon: hapus `channel_binding=require` yang
  menyebabkan Prisma gagal `P1001`; pakai satu `DATABASE_URL` Neon dengan
  `sslmode=require`.
- `seed.ts` dirapikan dengan helper `upsertUser`/`ensureFacility` dan
  dukungan env `SEED_STAFF`, `SEED_FACILITY_*`, `SEED_*_EMAIL/USERNAME/NAME`
  (fallback nama lama `SEED_DEV_*` tetap ada).

### Verified
- E2E publik: `/health` (Neon up), `/docs`, register pasien publik, login,
  `/auth/me`, admin login + `/patients/stats` + buat pasien, sync
  push/pull, super admin login; admin web Playwright login + dashboard +
  halaman pasien dengan 0 console error.
- Test: backend 5 suite/25 test lulus; frontend 287 test lulus; admin-web
  lint/build lulus; APK debug dengan URL publik berhasil dibangun.

## [0.3.1] - 2026-12-17

### Added
- **Auth nyata di APK Flutter:** halaman awal `AuthGate` (splash → Welcome/
  Login/Register) memakai backend NestJS; register publik hanya membuat role
  `PATIENT` + profil pasien (biodata, email/username, password), login
  email/username + password, panggil `/auth/me`, simpan access/refresh token
  di `flutter_secure_storage`, arahkan shell sesuai role server, dan logout
  menghapus token. Role picker demo hanya tersisa lewat
  `--dart-define=DEMO_MODE=true`.
- **Sesi offline:** setelah pernah login, token + sesi + data lokal tetap
  dapat membuka aplikasi saat offline lalu memvalidasi ulang saat online.
- **Admin-only patient registration di APK:** tombol/form pendaftaran pasien
  dihapus dari flow tenaga medis; `RolePolicy` dan UI hanya mengizinkan
  `admin` (`HOSPITAL_ADMIN`/`SUPER_ADMIN`). Dashboard admin menampilkan
  “Total Pasien” dari `/patients/stats` + daftar pasien dengan indikator sync.
- **Sinkronisasi offline-first gaya WhatsApp:** schema SQLite v3 (metadata
  `client_id`, `remote_id`, `sync_status`, `sync_version`, `deleted_at`,
  `updated_at`; tabel `sync_outbox`), penulisan lokal + outbox atomik,
  `SyncService` push batch idempotent ke `/sync/push` per resource,
  pull inkremental berbasis cursor `updatedAt` dari `/sync/pull`, tombstone
  soft-delete, dan penanganan kegagalan (`failed`) tanpa loop retry.
- **Indikator status sync:** ikon jam (pending), centang dua biru (synced),
  ikon error + keterangan (failed) pada Istoria, notifikasi, pasien admin,
  stok obat, dan jadwal dokter; tombol sinkron manual di AppBar + sinkron
  otomatis setelah tulis, app start, dan resume.
- **Backend sync extension:** resource read-only `users` (staf fasilitas tanpa
  hash password), field `serverId` opsional pada push untuk baris buatan REST,
  serta dukungan pasien sync `SUPER_ADMIN` tanpa `facilityId`.
- **Konfigurasi Android & API:** `--dart-define=API_BASE_URL` (default
  emulator `http://10.0.2.2:3000`, dokumentasi IP LAN untuk HP fisik),
  permission `INTERNET`, dependensi `http` dan `flutter_secure_storage`.
- **Test:** unit/widget/integration Flutter untuk auth controller, alur
  register/login/logout/role routing, offline restore, admin stats, sync
  offline→online, retry tanpa duplikasi, pull dua arah/perangkat lain,
  tombstone, failed push 403, dan indikator status; test backend tambahan
  untuk pull `users` + fallback `serverId`.

### Changed
- Token `ROLE` register publik tetap ditolak backend; role lokal Flutter
  memetakan `HOSPITAL_ADMIN`/`SUPER_ADMIN` ke shell `admin` dengan role server
  tersimpan di sesi.
- Test fase 1 yang mengasumsikan mode offline-only/no-network dan pendaftaran
  pasien oleh tenaga medis disesuaikan dengan fase 2 tanpa menghilangkan
  perilaku offline.
- Versi aplikasi Flutter dinaikkan ke `0.3.1+25`; versi
  `backend/` dan `admin-web/` dinaikkan ke `0.3.1`.
- Dokumentasi diperbarui: `docs/releases/v0.3.1.md`,
  `docs/BACKEND_ARCHITECTURE.md`, `docs/SCHEMA.md`, `docs/KNOWN_ISSUES.md`,
  `README.md`.

### Validasi
- `cd frontend && dart format .` — bersih.
- `cd frontend && flutter analyze` — `No issues found!`.
- `cd frontend && flutter test` — 287 test lulus.
- `cd frontend && flutter build apk --debug` — lihat `docs/releases/v0.3.1.md`.
- `cd backend && npm run build && npm test` — 5 suite / 25 test lulus.
- `cd admin-web && npm run lint && npm run build` — lulus.

## [0.3.0] - 2026-12-17

### Added
- **Monorepo:** `frontend/` (aplikasi Flutter dipindahkan dengan `git mv`),
  `backend/` (NestJS + Prisma/PostgreSQL), `admin-web/` (React + Vite), dan
  `docs/` tetap di root.
- **Backend NestJS + PostgreSQL/Neon + Prisma:** schema `Facility`, `User`,
  `Patient`, `MedicalRecord`, `Prescription`, `Notification`,
  `MedicineStock`, `DoctorSchedule`, `RefreshToken`, `AuditLog`; migration
  `20261217071835_init`; seed super admin dari env (`SUPER_ADMIN_*`) dengan
  opsi dev staff (`SEED_DEV_STAFF=true`); `.env.example` tanpa secret.
- **Auth:** register publik hanya role `PATIENT` + profil pasien; login email
  atau username; JWT access + refresh token dengan rotasi/revoke; hash
  password bcrypt cost 12; `GET /auth/me`; tidak ada registrasi publik
  staf/admin.
- **RBAC & endpoint:** role `PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`,
  `HOSPITAL_ADMIN`, `SUPER_ADMIN`; facility scoping; manajemen fasilitas,
  akun staf, dan assign/ubah role (SUPER_ADMIN); pasien admin-only (stats,
  today consultations, CRUD admin); rekam medis append-only (SOAP + audit
  metadata, tanpa PATCH/DELETE); resep multi-item; notifikasi pasien; stok
  obat CRUD + adjust; jadwal dokter CRUD + filter tanggal/jam/kehadiran;
  validasi DTO `class-validator`, CORS, rate limit, Swagger `/docs`, `/health`.
- **Fondasi offline sync:** field `clientId`/`updatedAt`/`deletedAt`/
  `syncVersion` + `POST /sync/pull` dan `POST /sync/push` batch
  transaksional-idempotent, facility-scoped, append-only untuk rekam
  medis/resep.
- **Test backend:** 5 suite Jest/Supertest (24 test) untuk auth, RBAC,
  admin-only patient registration, rekam medis/notifikasi/today consultations,
  stok, jadwal, dan sync.
- **Admin web minimum:** login admin, dashboard jumlah pasien, pasien
  (daftar + tambah), konsultasi hari ini read-only, stok obat, jadwal &
  kehadiran dokter, pengguna & role khusus SUPER_ADMIN.
- **Dokumentasi:** `docs/BACKEND_ARCHITECTURE.md`,
  `docs/releases/v0.3.0.md`, update `PRD.md`, `ROADMAP.md` (v0.3.0 `[x]`,
  v0.3.1 tetap `[ ]`), `SCHEMA.md`, `SECURITY_LIMITS.md`,
  `KNOWN_ISSUES.md`, `README.md`.

### Changed
- Versi aplikasi Flutter dinaikkan ke `0.3.0+24`; `backend/` dan `admin-web/`
  memakai versi `0.3.0`.
- Seluruh perintah/test Flutter dijalankan dari `frontend/`; `dart format .`,
  `flutter analyze`, dan `flutter test` (268 test) lulus dari folder baru.
- `IstoriaMedApp` meneruskan prop `clock` opsional ke shell agar test jadwal
  admin deterministik dan tidak bergantung jam dinding.

### Validasi
- `cd frontend && dart format .`: 163 file, 0 perubahan.
- `cd frontend && flutter analyze`: `No issues found!`.
- `cd frontend && flutter test`: 268 test lulus.
- `cd backend && npm run build`: lulus.
- `cd backend && npm test`: 5 suite, 24 test lulus (PostgreSQL).
- `cd backend && npx prisma migrate deploy && npm run prisma:seed`: sukses,
  seed idempotent.
- Runtime smoke: `GET /health` ok, `/docs` 200, `POST /auth/login` super admin
  mengembalikan token.
- `cd admin-web && npm run lint && npm run build`: lulus.
- Catatan: kredensial Neon tidak tersedia di environment; verifikasi memakai
  PostgreSQL 16 lokal via Docker. Integrasi Flutter dengan API dijadwalkan
  v0.3.1.

## [0.2.0] - 2026-12-17

### Added
- **Role Admin Rumah Sakit (`UserRole.admin`)**: role non-klinis pada model
  enum, `RolePolicy`, layar pemilihan role (Pasien, Dokter, Perawat, Bidan,
  Admin), role switcher demo, badge profil, dan akun demo
  `demo-admin-001` dengan teks terlokalisasi Tetum/Português/Indonesia.
  Admin tidak memiliki tombol `+` pemeriksaan, tidak dapat menulis SOAP/A/P
  atau rekam medis, dan tidak dapat mengakses pemeriksaan sebagai tenaga
  medis.
- **Shell admin lima tab** (`AdminShell`): Operasional/Admin, Konsultasi Hari
  Ini, Stok Obat, Jadwal Dokter, dan Profil. Shell pasien/tenaga medis tetap
  tidak berubah; `RoleHomeShell` memilih shell sesuai role aktif.
- **Pendaftaran pasien oleh admin** dari halaman Operasional dengan memakai
  ulang form pendaftaran pasien yang sudah ada (tanpa telepon, `birth_year`
  derivasi dari tanggal lahir, peringatan duplikasi).
- **Stok obat rumah sakit**: tabel `medicine_stocks`, model
  `MedicineStock`, repository CRUD + tambah/kurangi stok
  (`MedicineStockRepository`), halaman admin dengan indikator stok menipis.
- **Konsultasi hari ini**: `MedicalRecordRepository.listConsultationsOnLocalDay`
  dan model `ConsultationEntry`; halaman admin read-only tanpa tombol
  edit/hapus berisi pasien, dokter/pemeriksa, waktu, keluhan, diagnosis, dan
  fasilitas.
- **Jadwal & kehadiran dokter**: tabel `doctor_schedules`, model
  `DoctorSchedule`, repository CRUD + filter tanggal/jam + penanda
  hadir/tidak hadir (`DoctorScheduleRepository`), halaman admin dengan
  pemilih dokter, tanggal, jam mulai/selesai, status hadir, dan filter
  tanggal + jam.
- **Schema v2** (`DatabaseSchema.version = 2`) dengan migration nyata v1 → v2
  (`migration_v2.dart`): rebuild tabel `users` untuk CHECK role `admin` dan
  pembuatan tabel/index operasional. Migration aman untuk database lama
  dengan data/foreign key anak dan diuji pada `migration_test.dart`.
- Test baru: matriks role admin, ARB tiga locale, repository operasional
  admin, widget test shell/operasi admin, dan role selection admin/data
  pasien kosong.

### Changed
- **Seeder demo tidak lagi mengisi data pasien/medis fiktif** (pasien,
  `medical_records`, `prescriptions`, `notifications`). Seeder hanya membuat
  akun staf minimal `admin`, `doctor`, `nurse`, dan `midwife`; data
  pasien/medis/stok/jadwal mulai kosong dan diinput lewat admin.
  `medicine_stocks` dan `doctor_schedules` juga tidak di-seed. Marker seed
  menjadi versi `2`.
- Akun aktif default instalasi baru berganti ke `demo-admin-001` karena data
  pasien kosong. `ActiveAccountController` menyediakan fallback ke akun staf
  yang tersedia bila akun aktif lama hilang; layar pemilihan role menampilkan
  pesan jelas bila belum ada akun pasien.
- Reset demo menghapus juga `medicine_stocks` dan `doctor_schedules`, lalu
  mengembalikan seed akun staf, akun admin default, dan locale Tetum.
- `PatientRegistrationPage` mengizinkan admin (capability `registerPatient`)
  selain tenaga medis.
- `docs/PRD.md`, `docs/SCHEMA.md`, `docs/SECURITY_LIMITS.md`,
  `docs/KNOWN_ISSUES.md`, `docs/ROADMAP.md`, dan `README.md` diperbarui untuk
  role admin, operasional admin, schema v2, dan keputusan data pasien kosong.
- `pubspec.yaml`: versi aplikasi `0.2.0+23`.

### Validasi
- `dart format .`: bersih (163 file).
- `flutter analyze`: `No issues found!`.
- `flutter test`: 268 test lulus (unit, widget, integration).
- `flutter build apk --debug`: berhasil (`build/app/outputs/flutter-apk/app-debug.apk`).

## [0.1.2] - 2026-12-17

### Changed
- Form pendaftaran pasien tidak lagi memiliki input tahun lahir terpisah.
  Tanggal lahir wajib diisi dan `birth_year` diturunkan otomatis dari
  `birth_date` saat disimpan agar tetap kompatibel dengan schema/repository
  lama. Teks ARB dan validasi disesuaikan; alur tanpa telepon serta peringatan
  duplikasi tetap berjalan.
- Pemilih bahasa (Tetum/Português/Indonesia) dipindahkan dari kartu di Profil
  ke halaman Pengaturan (`SettingsPage`) yang dibuka melalui tombol gerigi di
  Profil. Perubahan locale tetap instan dan tersimpan di `app_settings`.
- Sidik jari pada Profil dan flow identifikasi pasien kini memicu verifikasi
  biometrik nyata perangkat Android melalui `local_auth` (`biometricOnly`) dan
  `LocalAuthBiometricService`. Jika berhasil, pasien demo dipilih melalui token
  dummy. Kegagalan/pembatalan/perangkat tidak mendukung menampilkan pesan
  jelas dan fallback simulasi berlabel SIMULASI tetap tersedia. Tidak ada
  citra/template biometrik yang disimpan.
- Konfigurasi Android: permission `USE_BIOMETRIC` dan `USE_FINGERPRINT`,
  `MainActivity` memakai `FlutterFragmentActivity`, tema `Theme.AppCompat`.
- `pubspec.yaml`: menambahkan `local_auth: ^3.0.4` dan versi aplikasi
  `0.1.2+22`.

### Added
- Abstraksi `BiometricService`/`BiometricAuthResult` agar dapat di-mock pada
  test.
- Halaman Pengaturan dan key ARB `settingsTitle`/`settingsSubtitle` beserta
  teks biometrik baru untuk Tetum, Português, dan Indonesia.
- Test `test/widget/settings_page_test.dart`,
  `test/widget/biometric_flow_test.dart`, dan
  `test/helpers/fake_biometric_service.dart`, serta pembaruan test validasi,
  pendaftaran, lokalisasi, aksesibilitas, profil, dan penjaga manifest.
- Dokumentasi `docs/releases/v0.1.2.md`.

### Validasi
- `dart format .`: bersih.
- `flutter analyze`: `No issues found!`.
- `flutter test`: 253 test lulus (unit, widget, dan integration).
- `flutter build apk --debug`: berhasil menghasilkan
  `build/app/outputs/flutter-apk/app-debug.apk`.

## [0.1.1] - 2026-12-17

### Added
- Layar pemilihan role/akun demo (`RoleSelectionPage`) tampil saat aplikasi
  dibuka sebelum masuk ke shell:
  - Pilihan Pasien, Dokter, Perawat, dan Bidan memakai akun dummy yang sudah
    ada melalui `ActiveAccountController.switchToRole`; role baris pengguna di
    database tidak pernah diubah.
  - Label DEMO/SIMULASI yang jelas, state loading/error, tombol lanjut, dan
    semantics aksesibilitas untuk setiap opsi role.
  - Setelah lanjut, pasien melihat 4 tab tanpa tombol `+`, sedangkan tenaga
    medis melihat shell dengan tombol `+` tengah.
  - Pilihan awal mengikuti role aktif saat ini; pengguna tetap dapat memilih
    ulang dari layar awal dan mengganti role lewat Switch Role demo di Profil.
- Key ARB baru untuk Tetum, Português, dan Indonesia.
- Test `test/widget/role_selection_test.dart`,
  `test/integration/role_selection_flow_test.dart`, serta penambahan key
  localization di `test/unit/localization_test.dart`.
- Dokumentasi `docs/releases/v0.1.1.md`.

### Changed
- `lib/app/app.dart`: `IstoriaMedApp` menampilkan `RoleSelectionPage` lebih
  dulu saat `activeAccountController` tersedia (dapat dilewati eksplisit
  dengan `showRoleSelectionOnStart: false` untuk test shell).
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.1.1+21`.
- `docs/ROADMAP.md`: milestone `v0.1.1` ditambahkan.

### Validasi
- `dart format .`: 140 file diperiksa, 0 perubahan tersisa.
- `flutter analyze`: `No issues found!`.
- `flutter test`: 249 test lulus (unit, widget, dan integration).

## [0.1.0] - 2026-12-17

### Added
- Feature freeze fase 1 dan release candidate lokal `0.1.0+20`.
- Reset data demo debug/demo:
  - `DemoResetService` (`lib/data/repositories/demo_reset_service.dart`)
    menghapus seluruh data lokal dalam satu transaksi (urutan foreign key aman)
    lalu menjalankan ulang `DemoSeeder` fiktif.
  - Kartu Reset Data Demo di Profil (`lib/features/profile/profile_page.dart`)
    dengan dialog konfirmasi (`lib/features/profile/widgets/demo_reset_dialog.dart`),
    hanya dirender saat `showRoleSwitcher = kDebugMode`; setelah reset akun
    kembali ke pasien demo, locale ke Tetum, dan riwayat dimuat ulang.
  - Key ARB baru untuk Tetum, Português, dan Indonesia.
- Test `test/integration/demo_reset_test.dart` dan
  `test/widget/demo_reset_test.dart`, serta penjaga statis gating debug di
  `test/unit/phase1_acceptance_test.dart`.
- Dokumentasi `docs/SECURITY_LIMITS.md` dan `docs/KNOWN_ISSUES.md`.
- Laporan rilis `docs/releases/v0.1.0.md` termasuk checklist RC lokal dan
  langkah smoke test perangkat manual.

### Changed
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.1.0+20`.
- `README.md` dan `docs/PHASE1_ACCEPTANCE_MATRIX.md` dirapikan untuk RC lokal
  (fitur, reset demo, batasan keamanan, known issues, bukti test 243).
- Tidak ada fitur baru di luar scope, perubahan schema, atau dependensi baru.

### Validasi
- `dart format .`: 137 file diperiksa, 0 perubahan.
- `flutter analyze`: `No issues found!`.
- `flutter test`: 243 test lulus.
- `flutter build apk --debug`: berhasil menghasilkan
  `build/app/outputs/flutter-apk/app-debug.apk`.

### Known issues
- Smoke test perangkat Android fisik dan airplane mode fisik belum dijalankan
  karena tidak ada perangkat/emulator Android di environment; lihat
  `docs/KNOWN_ISSUES.md`.

## [0.0.19] - 2026-12-17

### Added
- `SchemaMigrator` (`lib/data/database/migrations/schema_migrator.dart`)
  sebagai runner migration schema berurutan yang terhubung dengan
  `AppDatabase.upgradeSchema`; menolak database lebih baru dan migration
  yang belum tersedia.
- `test/integration/migration_test.dart` untuk reopen database v1,
  upgrade v1 → v3 lewat `onUpgrade` nyata dengan data lama tetap utuh,
  no-op versi sama, penolakan migration hilang, dan seed tidak tergandakan.
- `test/integration/phase1_regression_test.dart` untuk regression alur
  pasien, locale, role switch, pencarian ambigu, pendaftaran pasien tanpa
  telepon, simpan pemeriksaan atomik, audit immutable, batas A/P, QR aman,
  mock biometrik, serta force close/reopen persistence.
- `test/widget/phase1_regression_widget_test.dart` untuk cold start UI,
  ganti bahasa/role tanpa restart, dan buka ulang aplikasi dari database
  yang sama.
- `test/unit/phase1_acceptance_test.dart` untuk penjaga kriteria global
  (tanpa SQL di UI, Switch Role di-gate debug, tanpa registrasi tenaga
  medis, tanpa edit/hapus Istoria, tanpa izin jaringan).
- `docs/PHASE1_ACCEPTANCE_MATRIX.md` yang memetakan acceptance criteria
  fase 1 ke file test.
- Laporan rilis `docs/releases/v0.0.19.md` termasuk catatan validasi
  perangkat.

### Changed
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.19+19`.

### Validasi
- `dart format .`: 133 file diperiksa, 0 perubahan tersisa.
- `flutter analyze`: `No issues found!`.
- `flutter test`: 239 test lulus.
- `flutter build apk --debug`: berhasil.

### Known issues
- Smoke test perangkat Android fisik dan airplane mode fisik belum
  dijalankan karena tidak ada perangkat/emulator Android di environment;
  langkah manual tercatat di `docs/releases/v0.0.19.md`.

## [0.0.18] - 2026-12-17

### Added
- Dialog konfirmasi perubahan belum disimpan
  (`lib/core/widgets/unsaved_changes_dialog.dart`) dengan `PopScope` pada
  form pendaftaran pasien dan form SOAP pemeriksaan.
- Semantics aksesibilitas untuk tab navigasi, tombol `+` tenaga medis,
  badge DEMO, kartu pencarian, timeline Istoria, pengingat, serta state
  loading/error/empty dengan `liveRegion`.
- Test baru untuk aksesibilitas, konfirmasi unsaved changes, layout
  full-flow pada ukuran layar target, query plan, flow offline, dan
  pemeriksaan statis tanpa dependensi jaringan.
- Key ARB baru untuk label semantics, state loading, dan dialog
  unsaved changes pada locale Tetum, Português, dan Indonesia.
- Laporan rilis `docs/releases/v0.0.18.md`.

### Changed
- Touch target ditingkatkan: `materialTapTargetSize: padded` dan ukuran
  minimum 48×48 dp untuk tombol teks.
- Hardening startup: kegagalan memuat locale tidak mencegah aplikasi
  dibuka; error database ditampilkan melalui `ErrorStateView` dengan retry.
- `MedicalRecordRepository.listByPatient` dan `listByExaminer` memakai
  `ORDER BY created_at DESC` agar mengikuti indeks tanpa temp B-tree;
  tie-break `id` dilakukan di Dart.
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.18+18`.
- `docs/ROADMAP.md`: milestone v0.0.18 ditandai selesai.

### Validasi
- `dart format .`: 128 file diperiksa, 0 perubahan.
- `flutter analyze`: tidak ada issue.
- `flutter test`: seluruh test lulus.

### Known issues
- Uji airplane mode dan build/install Android fisik belum dijalankan karena
  tidak ada perangkat/emulator Android di environment; verifikasi offline
  dilakukan melalui pemeriksaan statis dan integration test SQLite lokal.

## [0.0.17] - 2026-12-17

### Added
- Dukungan tiga bahasa: Tetum (`tet`, default), Português (`pt`), dan
  Indonesia (`id`) melalui ARB `lib/l10n/app_tet.arb`, `app_pt.arb`,
  `app_id.arb`, konfigurasi `l10n.yaml`, dan kode generated di
  `lib/l10n/generated/`.
- `LocaleController` (`lib/data/providers/locale_controller.dart`) dengan
  default `tet`, fallback locale tak dikenal ke `tet`, dan persistensi ke
  `app_settings` key `locale` sehingga bertahan setelah restart.
- `LocaleScope` (`lib/app/providers/locale_scope.dart`) dan pemilih bahasa
  `LanguageSelectorCard` di halaman Profil untuk mengganti locale instan
  tanpa restart.
- `LocaleDateFormatter` (`lib/core/utils/locale_date_formatter.dart`) untuk
  format tanggal/waktu sesuai locale.
- Test paritas key ARB, persistensi locale, dan widget tiga bahasa
  (`test/unit/localization_test.dart`,
  `test/integration/locale_controller_test.dart`,
  `test/widget/localization_widget_test.dart`).
- Laporan rilis `docs/releases/v0.0.17.md`.

### Changed
- Seluruh label UI statis dipindahkan ke resource localization;
  input rekam medis/nama orang tetap ditampilkan apa adanya.
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.17+17`;
  ditambahkan `flutter_localizations`, `intl`, dan `flutter: generate: true`.
- `docs/ROADMAP.md`: milestone v0.0.17 ditandai selesai.

### Validasi
- `dart format .`: 121 file diperiksa, 0 perubahan.
- `flutter analyze`: tidak ada issue.
- `flutter test`: 209 test lulus.

## [0.0.6] - 2026-12-17

### Added
- Shell navigasi pasien empat tab (`AppTab`, `PatientShell`) dengan urutan
  Beranda, Istoria, Notifikasi, Profil, state tab yang dipertahankan, dan
  perilaku tombol back (`lib/app/shell/`).
- Halaman placeholder modular untuk fitur Home, Istoria, Notifications, dan
  Profile (`lib/features/`).
- Widget test `PatientShell` untuk urutan tab, perpindahan tab, retensi
  state, tombol back, dan layar kecil (`test/widget/patient_shell_test.dart`).
- Laporan rilis `docs/releases/v0.0.6.md`.

### Changed
- `AppShell` menerima `bottomNavigationBar` opsional; `IstoriaMedApp` memakai
  `PatientShell` sebagai halaman awal akun pasien.
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.6+6`.
- `docs/ROADMAP.md`: milestone v0.0.6 ditandai selesai.

### Validasi
- `dart format .`: 48 file diperiksa, 0 perubahan.
- `flutter analyze`: tidak ada issue.
- `flutter test`: 65 test lulus.

## [0.0.5] - 2026-12-17

### Added
- Model typed untuk `User`, `MedicalRecord`, `Prescription`, dan
  `Notification` beserta enum role dan mapping SQLite
  (`lib/data/models/`).
- `DateCodec` dan `IdGenerator` untuk mapping tanggal konsisten dan
  pembuatan ID lokal (`lib/core/utils/`).
- Repository typed untuk user, medical record, prescription, notification,
  dan app settings di atas `BaseRepository` tanpa SQL di layer widget
  (`lib/data/repositories/`).
- `RolePolicy` terpusat dengan matriks capability role fase 1
  (`lib/core/policy/role_policy.dart`).
- `ActiveAccountController` dan `ActiveAccountScope` untuk memuat,
  menyimpan, dan mengganti akun aktif demo berdasarkan role
  (`lib/data/providers/`, `lib/app/providers/`).
- Unit test model, date codec, dan role policy serta integration test
  repository dan active account controller.

### Changed
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.5+5`.
- `docs/ROADMAP.md`: milestone v0.0.5 ditandai selesai.

### Validasi
- `dart format --output=none --set-exit-if-changed .`: lulus.
- `flutter analyze`: tidak ada issue.
- `flutter test`: 59 test lulus.

## [0.0.3] - 2026-12-17

### Added
- Schema SQLite version 1 (`lib/data/database/database_schema.dart`) untuk
  tabel `users`, `medical_records`, `prescriptions`, `notifications`, dan
  `app_settings` beserta constraint CHECK, foreign key `RESTRICT`, dan 13
  indeks sesuai `docs/SCHEMA.md`.
- Helper database `AppDatabase` (`lib/data/database/app_database.dart`) dengan
  nama database stabil `istoriamed_tl.db`, `PRAGMA foreign_keys = ON`,
  transaksi, serta kerangka migration berurutan.
- Basis repository `BaseRepository`
  (`lib/data/repositories/base_repository.dart`) untuk akses koneksi dan
  transaksi tanpa SQL di layer UI.
- Integration test schema SQLite nyata
  (`test/integration/database_schema_test.dart`) dengan `sqflite_common_ffi`
  yang memverifikasi tabel, kolom, indeks, foreign key, constraint, transaksi
  rollback, serta persistensi data setelah database ditutup dan dibuka lagi.
- Dependensi `sqflite`, `path`, dan `sqflite_common_ffi` (dev) pada
  `pubspec.yaml`.
- Laporan rilis `docs/releases/v0.0.3.md`.

### Changed
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.3+3`.
- `docs/ROADMAP.md`: milestone v0.0.3 ditandai selesai.

### Known issues
- Tidak ada emulator/perangkat Android di environment, sehingga verifikasi
  database pada perangkat Android nyata dan build APK tidak dijalankan pada
  sesi ini; integration test memakai `sqflite_common_ffi` di host.

## [0.0.2] - 2026-12-17

### Added
- Tema Material 3 untuk mode terang dan gelap (`lib/app/theme/app_theme.dart`)
  dengan seed color teal dan ukuran minimum tombol 48 px.
- App shell dasar (`lib/app/shell/app_shell.dart`) dengan AppBar, indikator
  `DEMO`, dan area konten `SafeArea` yang aman dari overflow.
- Komponen state view reusable (`lib/core/widgets/state_views.dart`):
  `LoadingStateView`, `ErrorStateView`, dan `EmptyStateView`.
- Komponen `DemoBadge` (`lib/core/widgets/demo_badge.dart`) dengan semantics
  label.
- Konfigurasi Android: nama aplikasi `IstoriaMed-TL` melalui
  `android/app/src/main/res/values/strings.xml`, `allowBackup="false"`.
- Widget test untuk tema, app shell, state views, dan ketahanan layout pada
  ukuran layar 320x480, 360x640, dan 412x915.
- Laporan rilis `docs/releases/v0.0.2.md`.

### Changed
- `lib/app/app.dart`: `IstoriaMedApp` memakai `AppTheme.light` dan
  `AppTheme.dark`, `themeMode` default mengikuti sistem, dan `home` berupa
  `AppShell`.
- `AndroidManifest.xml`: label aplikasi memakai string resource
  `@string/app_name` dan backup dinonaktifkan.
- `pubspec.yaml`: versi aplikasi dinaikkan menjadi `0.0.2+2`.
- `docs/ROADMAP.md`: milestone v0.0.2 ditandai selesai.

### Known issues
- Tidak ada emulator/perangkat Android di environment, sehingga verifikasi
  pembukaan aplikasi dalam light/dark mode dilakukan melalui widget test dan
  build APK tidak dijalankan pada sesi ini.

## [0.0.1] - 2026-12-17

### Added
- Baseline proyek Flutter Android offline-first `istoriamed_tl`
  (organization `com.istoriamed`) dengan struktur `lib/`, `test/`, dan
  `android/`.
- Halaman baseline Material yang menampilkan nama aplikasi dan indikator
  `DEMO`.
- Widget test baseline untuk memastikan judul aplikasi dan indikator
  `DEMO` tampil.
- Dokumentasi `docs/BASELINE_AUDIT.md` dan
  `docs/releases/v0.0.1.md`.
- Konfigurasi `.gitignore` untuk artefak build, `.dart_tool/`, `.idea/`,
  dan file environment `.env`.

### Changed
- Mengganti kode lama (backend NestJS dan frontend Isar/network) dengan
  proyek Flutter fase 1 tanpa backend/API/database remote.
- `docs/ROADMAP.md`: menandai milestone v0.0.1 dan aturan eksekusi yang
  telah terpenuhi sebagai selesai.

### Known issues
- Aplikasi belum diverifikasi berjalan di emulator/perangkat Android
  karena environment tidak menyediakan emulator/perangkat dan lisensi
  Android SDK belum diterima. APK debug berhasil dibangun di
  `build/app/outputs/flutter-apk/app-debug.apk`.
