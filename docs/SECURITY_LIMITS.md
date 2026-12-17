# Batasan Keamanan dan Privasi Fase 1

> Dokumen ini merangkum batas keamanan IstoriaMed-TL **release candidate lokal
> fase 1**. Aplikasi adalah prototipe lokal untuk validasi alur dan UX, bukan
> sistem rekam medis elektronik produksi dan belum memenuhi kewajiban regulasi
> atau sertifikasi RME.

## 1. Status data dan lingkungan

- Sejak v0.2.0 seeder hanya mengisi akun staf demo (`admin`, `doctor`,
  `nurse`, `midwife`) yang **fiktif** dan memakai penanda `DEMO`. Seeder
  tidak lagi membuat pasien, pemeriksaan, resep, atau notifikasi fiktif;
  data pasien/medis mulai kosong dan diinput melalui halaman admin atau
  flow tenaga medis.
- Jangan memasukkan data pasien nyata, nama nyata, nomor telepon nyata,
  tanggal lahir nyata, atau riwayat medis nyata ke aplikasi fase 1.
- Build demo selalu menampilkan indikator `DEMO` pada antarmuka.

## 2. Penyimpanan lokal

- Seluruh data disimpan di SQLite lokal (`sqflite`, database
  `istoriamed_tl.db`). **Database tidak dienkripsi secara default** oleh
  `sqflite`.
- Pemilik perangkat atau pihak dengan akses ke filesystem/backup perangkat
  dapat membaca atau memodifikasi database di luar aplikasi.
- `allowBackup="false"` diset pada Android manifest, tetapi ini bukan
  pengganti enkripsi at-rest atau manajemen perangkat.
- Data dapat hilang bila perangkat rusak, aplikasi dihapus, atau data
  dibersihkan. Belum ada backup atau sinkronisasi pada fase 1.

## 3. Kontrol akses dan role

- Role switcher hanya tersedia pada **debug/demo build** (`kDebugMode`) di tab
  Profil dan berlabel `SIMULASI`. Role switcher tidak boleh muncul pada build
  release/production.
- Akun aktif disimpan lokal di `app_settings`. Ini **bukan autentikasi aman**
  dan bukan RBAC server-side; siapa pun yang memegang perangkat dapat
  mengganti akun demo pada build debug/demo.
- Tidak ada pendaftaran mandiri sebagai dokter, perawat, bidan, atau admin.
  Akun staf hanya berasal dari seed demo.
- Perawat dan bidan hanya dapat mengisi S/O; bagian A/P dan resep
  disembunyikan serta ditolak oleh policy/repository pada fase 1.
- Role `admin` (Admin Rumah Sakit) adalah role **non-klinis** lokal: hanya
  dapat mendaftarkan pasien, mengelola stok obat (`medicine_stocks`),
  mengelola jadwal/kehadiran dokter (`doctor_schedules`), dan melihat
  konsultasi hari ini secara read-only. Admin tidak dapat menulis SOAP/A/P,
  membuat pemeriksaan, mengubah metadata audit, atau menghapus rekam medis.
  Pembatasan ini ditegakkan di `RolePolicy`, UI, dan repository; tetap bukan
  RBAC aman untuk produksi karena akun aktif/role switcher tersimpan lokal.
- Pasien tidak dapat mengakses fitur admin/staf (capability admin/staf
  ditolak oleh `RolePolicy`; shell pasien tidak merender tab admin).

## 4. Audit trail

- Metadata audit (`examiner_id`, `examiner_name`, `examiner_role`,
  `facility_name`, `created_at`) diisi otomatis dari akun tenaga medis aktif
  dan tidak dapat diubah melalui UI atau repository.
- Tidak ada fitur edit/hapus pemeriksaan pada fase 1.
- "Immutable" berarti tidak dapat diubah/dihapus **melalui aplikasi dan
  repository**. SQLite lokal tidak menjamin audit anti-tamper setara server
  terpusat; database tetap dapat dimodifikasi di luar aplikasi oleh pemilik
  perangkat.

## 5. Biometrik, QR, dan log

- Sidik jari fase 1 adalah **simulasi/mock** berlabel `SIMULASI` yang hanya
  memetakan token dummy demo. Tidak ada gambar sidik jari, template biometrik,
  atau biometrik mentah yang disimpan.
- QR identitas hanya berisi identifier demo opaque non-sensitif. QR tidak
  memuat nama lengkap, tanggal lahir, alergi, diagnosis, atau data kesehatan.
- Tidak ada logging data medis ke crash report, analytics, clipboard, atau
  layanan eksternal.

## 6. Jaringan dan telemetri

- Tidak ada backend, REST/GraphQL API, cloud database, login server, OTP,
  push notification jarak jauh, atau sinkronisasi.
- Android manifest tidak meminta izin `INTERNET` atau izin jaringan lain.
- Tidak ada dependensi atau panggilan jaringan/telemetri tersembunyi di
  `lib/`. Seluruh alur inti dirancang berjalan dalam airplane mode.

## 7. Reset data demo

- Reset data demo hanya tersedia di build debug/demo pada tab Profil dan
  memerlukan dialog konfirmasi.
- Reset menghapus seluruh data lokal (termasuk pasien/pemeriksaan, stok obat,
  jadwal dokter, dan preferensi akun/locale), lalu menjalankan ulang seed
  akun staf fiktif dalam satu transaksi dan mengembalikan akun default admin
  demo serta locale Tetum. Data pasien/medis kembali kosong.
- Reset tidak tersedia pada build release/production.

## 8. Kewajiban sebelum pilot dengan data nyata

Sebelum menggunakan data nyata atau menjadikan aplikasi sistem klinis aktif,
diperlukan minimal:

- review keamanan independen dan penilaian risiko;
- enkripsi at-rest dan manajemen kunci;
- kebijakan perangkat dan kontrol akses kuat (autentikasi nyata, bukan role
  switcher lokal);
- backup dan pemulihan;
- sinkronisasi aman dan audit server-side;
- persetujuan pengguna/pasien dan tata kelola data;
- tinjauan hukum/regulasi lokal Timor-Leste;
- validasi klinis dan operasional oleh tenaga kesehatan berwenang.

Lihat juga [`KNOWN_ISSUES.md`](KNOWN_ISSUES.md) dan
[`releases/v0.1.0.md`](releases/v0.1.0.md).

## 9. Catatan Keamanan Backend v0.3.0

- Backend NestJS menambahkan autentikasi JWT (access + refresh token) dan RBAC
  server-side untuk role `PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`,
  `HOSPITAL_ADMIN`, `SUPER_ADMIN`. Aplikasi Flutter di `frontend/` belum
  memakai autentikasi ini sampai v0.3.1.
- Password di-hash bcrypt (cost 12), refresh token dirotasi dan hash-nya
  disimpan, logout mencabut refresh token, rate limit dasar diterapkan, CORS
  dibatasi lewat `CORS_ORIGINS`.
- Secret (`DATABASE_URL` Neon, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`,
  kredensial seed super admin) hanya berasal dari environment dan tidak
  boleh di-commit. `backend/.env.example` hanya berisi placeholder.
- Rekam medis append-only di API (tidak ada endpoint update/delete) dan
  metadata audit diambil dari akun pemeriksa terautentikasi.
- Belum tersedia: enkripsi at-rest/enkripsi kolom, manajemen secret terpusat,
  rotasi kunci, rate limit terdistribusi, MFA, verifikasi lisensi medis,
  backup/DR, dan audit anti-tamper tingkat produksi. Backend belum boleh
  dipakai untuk data pasien nyata sebelum review keamanan/legal.
