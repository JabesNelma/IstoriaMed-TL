# IstoriaMed-TL --- Roadmap Fase 1

> **Rentang versi:** `v0.0.1` sampai `v0.3.1`\
> **Target fase 1 (`v0.0.1`–`v0.2.0`):** Flutter Android offline-first,
> SQLite lokal, tanpa backend\
> **Target fase 2 (`v0.3.0`–`v0.3.1`):** restrukturisasi monorepo, backend
> NestJS + PostgreSQL/Neon, panel admin web, lalu integrasi Flutter + sync
> offline-first.\
> **Status awal:** Semua item belum dikerjakan sampai diverifikasi pada
> repository.

Roadmap ini menggunakan versi semantik berurutan dalam rentang yang
diminta. Milestone produk yang lebih besar (setup, navigasi, istoria,
pemeriksaan, SOAP, localization) dipecah menjadi patch/minor milestone
kecil agar `/autodev` dapat mengerjakan dan `@tester` dapat
memverifikasi tanpa menandai pekerjaan besar selesai sekaligus.

## Aturan Eksekusi

-   [x] Baca `PRD.md`, `ROADMAP.md`, `SCHEMA.md`, lalu audit repository
    sebelum coding.
-   [x] Pertahankan implementasi dan UI yang sudah ada jika masih valid.
-   [x] Kerjakan versi secara berurutan; jangan melompati acceptance
    criteria.
-   [x] Setiap versi wajib menjalankan `dart format .`,
    `flutter analyze`, dan `flutter test`.
-   [x] Jangan mencentang versi jika test belum dijalankan atau gagal.
-   [x] Tidak boleh ada backend, API, remote database, atau network
    dependency pada fase ini.
-   [x] Gunakan data fiktif saja dan tampilkan indikator DEMO.

## Roadmap Versi

-   [x] **v0.0.1** - Audit proyek dan baseline Flutter. Verifikasi
    `flutter doctor`, versi Flutter/Dart, Android toolchain,
    `pubspec.yaml`, struktur `lib/` dan `test/`, serta git status.
    Buat/rapikan struktur dasar tanpa menghapus kode valid. **E2E/QA:**
    `flutter pub get`, `dart format .`, `flutter analyze`,
    `flutter test` berhasil pada baseline; app dapat dibangun dan dibuka
    di emulator Android.

-   [x] **v0.0.2** - Setup fondasi aplikasi dan tema. Implementasikan
    Material 3, theme light/dark, app shell, error/loading/empty state
    dasar, dan konfigurasi Android. **E2E/QA:** app dibuka dalam light
    dan dark mode; rotasi/perubahan ukuran layar tidak membuat overflow
    pada halaman shell; `flutter analyze` tanpa error dan semua test
    lulus.

-   [x] **v0.0.3** - Setup SQLite `sqflite` dan schema version 1. Buat
    database helper, foreign keys, migration awal, repository dasar,
    indeks, serta transaksi. Terapkan struktur sesuai `SCHEMA.md`.
    **E2E/QA:** integration test membuat database baru, memeriksa
    tabel/kolom/index, memastikan foreign key aktif, menutup lalu
    membuka database kembali, dan memverifikasi data tetap ada.

-   [x] **v0.0.4** - Seeder demo dan akun aktif. Seed pasien, dokter,
    perawat, bidan, beberapa pemeriksaan, resep, dan notifikasi fiktif
    hanya pada instalasi database baru. Default akun aktif adalah
    pasien. **E2E/QA:** fresh install menghasilkan jumlah seed yang
    konsisten; restart tidak menggandakan seed; seluruh user dummy
    memiliki role valid; semua data terhubung dengan foreign key.

-   [x] **v0.0.5** - Repository, model, dan policy role. Implementasikan
    model typed, mapping SQLite, repository, active account provider,
    serta capability policy terpusat. Tidak boleh ada SQL di widget.
    **E2E/QA:** unit test CRUD, nullability, mapping tanggal, pencarian,
    dan matriks role lulus; role tidak valid ditolak; pasien tidak
    memiliki capability pemeriksaan pasien lain.

-   [x] **v0.0.6** - Shell navigasi pasien: empat tab. Implementasikan
    Beranda, Istoria, Notifikasi, Profil sebagai empat tab dengan state
    dan routing konsisten. **E2E/QA:** widget/integration test
    memastikan urutan tab benar, Profil paling kanan, perpindahan tab
    tidak crash, back button bekerja, dan empat tab tampil pada akun
    pasien.

-   [x] **v0.0.7** - Profil gaya sosial + role switcher demo. Buat
    cover, avatar placeholder lokal, biodata, badge role, ringkasan
    riwayat, QR demo aman, dan simulasi sidik jari. Switch Role hanya
    tersedia di debug/demo build dan mengganti akun dummy, bukan
    mengubah role akun. **E2E/QA:** pasien tidak melihat badge tenaga
    medis; role dokter/perawat/bidan menampilkan badge yang benar;
    switcher tidak ada di release build; payload QR tidak memuat
    PII/PHI; biometric mock jelas berlabel SIMULASI.

-   [x] **v0.0.8** - Home pasien. Tampilkan kartu golongan darah/alergi,
    jadwal obat hari ini, dan kontrol berikutnya dari database lokal.
    Tambahkan empty state dan peringatan alergi. **E2E/QA:** test
    membuktikan hanya data akun aktif yang tampil; alergi kosong/tidak
    diketahui dibedakan dari "tidak ada alergi"; jadwal diurutkan benar;
    tidak ada data pasien lain bocor.

-   [x] **v0.0.9** - Istoria pribadi. Buat timeline kronologis, detail
    pemeriksaan, SOAP read-only, obat, fasilitas, dan metadata
    pemeriksa. **E2E/QA:** daftar hanya memuat `patient_id` akun aktif;
    urutan terbaru ke terlama; detail menampilkan
    pemeriksa/fasilitas/tanggal; field kosong ditampilkan sebagai "Tidak
    dicatat"; tidak ada tombol edit/hapus.

-   [x] **v0.0.10** - Notifikasi dan reminder lokal dalam aplikasi.
    Tampilkan reminder obat/kontrol, aksi "Sudah Diminum", persist
    status, dan pembentukan jadwal reminder dari resep. **E2E/QA:**
    menandai reminder mengubah `is_completed`; status bertahan setelah
    restart; reminder kontrol terbuat dari tanggal kontrol; jadwal obat
    mengikuti `reminder_times`; tidak ada reminder duplikat saat screen
    dibuka ulang.

-   [x] **v0.0.11** - Flow Pemeriksaan Pasien dan pencarian. Tambahkan
    tombol `+` tengah khusus tenaga medis, pencarian parsial nama,
    filter tanggal/tahun lahir, daftar hasil, dan pemilihan pasien yang
    tidak ambigu. **E2E/QA:** tombol `+` hanya muncul untuk
    doctor/nurse/midwife; pasien tidak dapat membuka flow; pencarian
    nama parsial dan tahun lahir benar; hasil ganda memerlukan pilihan
    eksplisit; pasien aktif pribadi tidak tertukar dengan pasien yang
    sedang diperiksa.

-   [x] **v0.0.12** - Pendaftaran pasien baru tanpa telepon. Buat form
    pendaftaran dari flow pemeriksaan dengan nama wajib, tanggal
    lahir/tahun lahir, biodata opsional, dan `phone` nullable.
    **E2E/QA:** pasien baru tersimpan dengan role `patient`; pasien
    tanpa telepon berhasil dibuat; tanggal lahir masa depan ditolak;
    nama kosong ditolak; kemungkinan duplikasi memberi warning tetapi
    tidak auto-merge.

-   [x] **v0.0.13** - Ringkasan pra-pemeriksaan dan simulasi
    identifikasi biometrik. Tampilkan alergi, riwayat sebelumnya,
    pemeriksa terdahulu, dan facility. Mock fingerprint memilih pasien
    demo yang telah dipetakan; jangan menyimpan biometrik mentah.
    **E2E/QA:** alergi terlihat jelas; riwayat benar milik pasien
    terpilih; pemeriksa terdahulu tampil; mock biometric berlabel
    SIMULASI; tidak ada gambar/template sidik jari tersimpan.

-   [x] **v0.0.14** - Form SOAP tahap 1: Subjective dan Objective. Buat
    input keluhan utama, tekanan darah sistolik/diastolik, suhu, berat
    badan, dan denyut nadi dengan validasi dan satuan. **E2E/QA:**
    keluhan wajib; nilai non-numerik/negatif ditolak; field opsional
    dapat kosong; nilai ekstrem memerlukan konfirmasi; input tidak
    hilang saat validasi gagal.

-   [x] **v0.0.15** - Form SOAP tahap 2: Assessment dan Plan berdasarkan
    role. Dokter dapat mengisi diagnosis cepat/bebas dan resep;
    perawat/bidan default hanya mengisi S/O, A/P disembunyikan atau
    read-only. Tambahkan tanggal kontrol. **E2E/QA:** diagnosis cepat
    mencakup ISPA, Malaria, TB, Hipertensi, Diabetes, Diare, Demam
    Berdarah; diagnosis bebas tersimpan; nurse/midwife tidak dapat
    menulis A/P; frekuensi/durasi resep harus positif; tanggal kontrol
    lampau ditolak.

-   [x] **v0.0.16** - Simpan pemeriksaan dan audit trail atomik. Simpan
    medical record, prescriptions, dan notifications dalam satu
    transaksi. Metadata pemeriksa diambil dari akun aktif dan tidak
    dapat diedit. Tidak ada edit/hapus pemeriksaan. **E2E/QA:** satu
    pemeriksaan menghasilkan relasi yang benar; kontrol otomatis membuat
    notifikasi; kegagalan insert resep/notifikasi me-rollback seluruh
    transaksi; metadata audit cocok dengan akun aktif; repository
    menolak perubahan metadata dan delete.

-   [x] **v0.0.17** - Internasionalisasi Tetum, Português, Indonesia.
    Tambahkan ARB, locale default `tet`, pemilih bahasa, dan perubahan
    locale instan. **E2E/QA:** semua tiga locale dapat dipilih tanpa
    restart; locale tersimpan setelah restart; tidak ada key UI penting
    yang hilang; input rekam medis/nama tidak diterjemahkan otomatis;
    format tanggal tampil sesuai locale.

-   [x] **v0.0.18** - Hardening UX, aksesibilitas, dan offline. Perbaiki
    overflow, touch target, semantics, pesan error, loading, empty
    state, konfirmasi form, dan query performance. Pastikan tidak ada
    kebutuhan internet. **E2E/QA:** jalankan seluruh flow utama dalam
    airplane mode; widget test untuk accessibility labels dan state;
    tidak ada overflow pada ukuran layar target; query
    pencarian/timeline menggunakan indeks.

-   [x] **v0.0.19** - Regression suite dan validasi perangkat fisik.
    Lengkapi unit/widget/integration tests untuk seluruh acceptance
    criteria fase 1, migration tests, serta smoke test pada Android
    fisik. **E2E/QA:** `flutter analyze` tanpa error; `flutter test`
    lulus; integration test seluruh flow lulus; cold start, force
    close/reopen, dan persistensi database terverifikasi; hasil
    pengujian perangkat dicatat.

-   [x] **v0.1.0** - Fase 1 feature freeze dan release candidate lokal.
    Rapikan dokumentasi, changelog, versi aplikasi, demo reset, batasan
    keamanan, serta daftar known issues. Tidak menambah fitur baru di
    luar scope. **E2E/QA:** seluruh test wajib lulus; tidak ada
    backend/network request; default Tetum; role switcher hanya
    debug/demo; data seed fiktif; app berjalan di Android fisik dan
    airplane mode; checklist PRD terpenuhi.

-   [x] **v0.1.1** - Layar pemilihan role/akun demo saat aplikasi
    dibuka sebelum masuk ke shell. Tampilkan pilihan Pasien, Dokter,
    Perawat, dan Bidan dengan label DEMO/SIMULASI yang jelas; pilihan
    memakai akun dummy yang sudah ada melalui
    `ActiveAccountController.switchToRole` tanpa mengubah role akun di
    database. Setelah lanjut, pasien tetap melihat empat tab tanpa tombol
    `+` dan tenaga medis melihat shell dengan tombol `+` tengah. Sediakan
    teks terlokalisasi Tetum/Português/Indonesia, aksesibilitas, serta
    cara ganti role setelah masuk (role switcher demo) dan memilih ulang
    dari layar awal. Tambahkan unit/widget/integration test untuk alur
    pemilihan role dan semua locale. Perbarui dokumentasi rilis,
    CHANGELOG, dan versi aplikasi `0.1.1+21`. **E2E/QA:** layar pemilihan
    role muncul sebelum shell; memilih dokter/perawat/bidan menampilkan
    tombol `+`; memilih pasien tidak menampilkan tombol `+`; role akun di
    database tidak berubah; `dart format .`, `flutter analyze`, dan
    `flutter test` lulus.

-   [x] **v0.1.2** - Perbaikan pendaftaran pasien, halaman Pengaturan, dan
    sidik jari asli Android. Hilangkan field tahun lahir terpisah dari form
    pendaftaran pasien (cukup tanggal lahir; `birth_year` diturunkan otomatis
    dari `birth_date`), pindahkan pemilih bahasa ke halaman Pengaturan yang
    dibuka dari tombol gerigi di Profil, dan ganti sidik jari mock dengan
    verifikasi biometrik native `local_auth` (`biometricOnly`, permission
    `USE_BIOMETRIC`, `FlutterFragmentActivity`) yang tetap menyediakan
    fallback simulasi berlabel SIMULASI tanpa menyimpan biometrik mentah.
    Perbarui ARB/teks ke tiga bahasa, test unit/widget/integration, dokumentasi
    rilis, CHANGELOG, dan versi aplikasi `0.1.2+22`. **E2E/QA:** form
    pendaftaran tidak memiliki input tahun lahir dan tetap menyimpan
    `birth_year`; alur tanpa telepon dan peringatan duplikasi tetap lulus;
    Pengaturan dapat dibuka dari Profil, perubahan locale instan dan persisten;
    tombol sidik jari memanggil prompt biometrik nyata, menangani gagal/batal/
    tidak tersedia dengan pesan jelas, dan fallback SIMULASI tetap memilih
    pasien demo; tidak ada penyimpanan biometrik mentah; `dart format .`,
    `flutter analyze`, `flutter test`, dan `flutter build apk --debug` lulus.

-   [x] **v0.2.0** - Role Admin Rumah Sakit dan operasional admin. Tambahkan
    role `admin` pada model enum, `RolePolicy`, layar pemilihan role (Pasien,
    Dokter, Perawat, Bidan, Admin) dengan akun demo admin dan lokalisasi
    Tetum/Português/Indonesia. Admin bukan tenaga medis: tanpa tombol `+`
    pemeriksaan SOAP dan tidak dapat menulis A/P/rekam medis. Buat shell admin
    lima tab (Operasional/Admin, Konsultasi Hari Ini, Stok Obat, Jadwal Dokter,
    Profil) tanpa merusak shell pasien/tenaga medis. Kemampuan admin:
    mendaftarkan pasien baru dengan form yang sudah ada (termasuk tanpa
    telepon, `birth_year` derivasi tanggal lahir, peringatan duplikasi);
    mengelola stok obat lewat tabel/migration `medicine_stocks` (CRUD,
    tambah/kurangi stok, indikator stok menipis); melihat konsultasi hari ini
    (tanggal lokal) read-only tanpa edit/hapus; mengelola jadwal & kehadiran
    dokter lewat `doctor_schedules` dengan filter tanggal + jam. Hapus data
    dummy demo pasien/medis dari seeder (hanya akun staf admin/dokter/perawat/
    bidan yang di-seed; data pasien/medis mulai kosong dan diinput lewat
    admin; sesuaikan role selection untuk data kosong secara wajar dan
    dokumentasikan keputusan). Update `RolePolicy` dan matriks role (pasien
    tetap tidak bisa mengakses fitur admin/staf). Schema migration v1 ke v2
    aman untuk database lama beserta migration tests. Perbarui `PRD.md`,
    `docs/SCHEMA.md`, `docs/releases/v0.2.0.md`, `CHANGELOG.md`,
    `docs/SECURITY_LIMITS.md`/`docs/KNOWN_ISSUES.md`, dan versi aplikasi
    `0.2.0+23`. **E2E/QA:** layar role menampilkan lima role termasuk Admin;
    memilih Admin membuka shell admin tanpa tombol `+`; admin dapat
    mendaftarkan pasien tanpa telepon dan pasien muncul di data/konsultasi;
    CRUD stok + tambah/kurangi + indikator menipis berfungsi; jadwal dokter
    dapat ditambah, difilter tanggal/jam, dan ditandai hadir/tidak hadir;
    konsultasi hari ini read-only tanpa tombol edit/hapus; seeder fresh install
    tidak berisi pasien/medis fiktif; migration v1 ke v2 mempertahankan data
    lama; teks admin tersedia di tiga locale; `dart format .`,
    `flutter analyze`, `flutter test`, dan `flutter build apk --debug` lulus.

-   [x] **v0.3.0** - Restrukturisasi monorepo + backend NestJS + PostgreSQL/Neon + admin web minimum. Pindahkan aplikasi Flutter yang ada ke `frontend/` dengan `git mv` (history terjaga), buat backend NestJS di `backend/` dengan Prisma/PostgreSQL siap Neon (tanpa commit secret; `.env.example` disediakan), dan panel admin web minimum di `admin-web/` (React + Vite) yang memanggil API. Backend mencakup: register publik hanya role `PATIENT` + profil pasien; login email/username + password dengan JWT access & refresh token, hash password aman, `/auth/me`, tanpa registrasi publik staf/admin; role `PATIENT`/`DOCTOR`/`NURSE`/`MIDWIFE`/`HOSPITAL_ADMIN`/`SUPER_ADMIN`; `SUPER_ADMIN` mengelola fasilitas, admin RS, tenaga medis, dan assign/ubah role; `HOSPITAL_ADMIN` mengelola pasien fasilitasnya, stok obat, jadwal/kehadiran dokter, konsultasi hari ini, dan statistik pasien; hanya admin yang boleh membuat pasien baru via panel admin (tenaga medis ditolak); Prisma schema `users`/`facilities`/`patients`/`medical_records` (SOAP + audit metadata, append-only tanpa update/delete)/`prescriptions` multi-item/`notifications`/`medicine_stocks`/`doctor_schedules`/refresh token/audit log; migration + seed super admin dari env (dev staff opsional); REST endpoint lengkap dengan validasi DTO, guard RBAC, facility scoping, CORS, rate limit, Swagger, dan health endpoint; fondasi sync offline-first (`clientId`/`updatedAt`/`deletedAt`/`syncVersion` + `sync pull/push` batch idempotent dan aman per user/fasilitas); unit/E2E test backend (Jest/Supertest) untuk auth, RBAC, registrasi pasien admin-only, today consultations, stocks, schedules, sync, dan penolakan lintas role/fasilitas. Admin web: login admin, dashboard jumlah pasien, daftar+tambah pasien, daftar pengguna + assign/ubah role (khusus super admin), konsultasi hari ini read-only, stok obat, jadwal/kehadiran dokter. Dokumentasi PRD/ROADMAP/SCHEMA, arsitektur backend + cara menjalankan, release note `docs/releases/v0.3.0.md`, CHANGELOG, README. **E2E/QA:** backend build + test + migrate/seed pada DB yang tersedia; admin-web build + lint; `dart format .`, `flutter analyze`, `flutter test` dari `frontend/`; tidak ada secret yang di-commit.

-   [x] **v0.3.1** - Integrasi Flutter dengan backend + auth/register + admin-only patient registration + offline sync gaya WhatsApp. Hubungkan aplikasi `frontend/` ke API NestJS (konfigurasi base URL + penyimpanan token aman), tambahkan layar login/register publik yang hanya membuat role `PATIENT` + profil pasien serta `/auth/me`, terapkan pendaftaran pasien baru oleh admin (HOSPITAL_ADMIN/SUPER_ADMIN) sesuai fasilitas dan tolak tenaga medis di APK, sinkronkan role aplikasi (`patient`, `doctor`, `nurse`, `midwife`, `admin`, super admin) dengan backend, dan implementasikan sinkronisasi offline-first bergaya WhatsApp: antrean lokal (outbox) untuk perubahan saat offline, push batch idempotent dengan `clientId`, pull inkremental berbasis `updatedAt`/cursor, penanganan konflik/append-only rekam medis, soft-delete/tombstone, serta indikator status sinkronisasi. Lengkapi test unit/widget/integration Flutter + backend terkait, dokumentasi, release note `docs/releases/v0.3.1.md`, CHANGELOG, dan versi aplikasi. **E2E/QA:** register/login/refresh/logout dari APK; pengguna baru hanya PATIENT; admin dapat mendaftarkan pasien dari APK dan tenaga medis ditolak; data pasien/rekam medis/notifikasi tersinkron dua arah antara SQLite lokal dan backend; mode airplane membuat perubahan masuk antrean lalu tersinkron saat online tanpa duplikasi; penolakan akses lintas role/fasilitas diuji; `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug`, dan seluruh test backend lulus.

-   [x] **v0.3.2** - Deployment produksi (Neon + VPS + Cloudflare Tunnel + Vercel). Hubungkan backend NestJS ke PostgreSQL Neon (migrasi + seed fasilitas rumah sakit dan akun admin/staf nyata tanpa label DEMO), deploy backend ke VPS `root@189.31.38.196` di `/opt/istoriamed/backend` sebagai service systemd yang listen di `0.0.0.0:3000`, pasang Cloudflare Tunnel (`cloudflared`) untuk URL HTTPS publik, deploy admin web React/Vite ke Vercel production dengan `VITE_API_URL` mengarah ke URL publik backend, SPA rewrite, favicon, dan CORS yang benar, dokumentasikan build Flutter dengan `--dart-define=API_BASE_URL=...`, serta verifikasi E2E melalui URL publik (health, register pasien, login, `/auth/me`, admin stats + buat pasien, sync push/pull, dan login + dashboard admin web di browser) tanpa commit secret. **E2E/QA:** `/health` publik OK dengan database Neon, `/docs` dapat diakses, seluruh alur API publik dan admin web lulus, 0 console error pada login/dashboard admin web, seluruh test backend/frontend/admin-web lulus dan build sukses; release note `docs/releases/v0.3.2.md` dan CHANGELOG diperbarui.

## Checklist Perintah QA

Jalankan dari root proyek:

``` bash
# Frontend Flutter (sejak v0.3.0 berada di folder frontend/)
cd frontend
flutter pub get
dart format .
flutter analyze
flutter test
cd ..

# Backend NestJS (butuh DATABASE_URL PostgreSQL/Neon)
cd backend
npm install
npm run build
npm test
cd ..

# Admin web
cd admin-web
npm install
npm run build
npm run lint
```

Build Android debug:

``` bash
cd frontend
flutter build apk --debug
```

Install ke perangkat yang terhubung (pastikan device target benar):

``` bash
flutter devices
flutter install
```

Untuk integration test, gunakan target device yang tersedia dan perintah
yang sesuai dengan konfigurasi proyek, misalnya:

``` bash
flutter test integration_test
```

Jika perintah integration test belum dikonfigurasi, konfigurasi runner
terlebih dahulu. Jangan melaporkan E2E lulus hanya karena unit test
lulus.

## Template Laporan Penyelesaian Versi

Salin template ini ke `docs/releases/vX.Y.Z.md` untuk setiap versi:

``` md
# vX.Y.Z — Nama milestone

## Perubahan
- ...

## Acceptance criteria
- [x] ...
- [ ] ...

## Validasi
- [ ] dart format .
- [ ] flutter analyze
- [ ] flutter test
- [ ] integration/E2E test
- [ ] Android physical-device smoke test (bila relevan)

## Hasil aktual
- ...

## Known issues / risiko
- ...

## Keputusan teknis
- ...

## Status
NOT STARTED / IN PROGRESS / BLOCKED / DONE
```

**Aturan:** checklist roadmap utama hanya dicentang setelah status
`DONE` didukung hasil test aktual.
