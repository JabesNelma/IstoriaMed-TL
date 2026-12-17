# IstoriaMed-TL --- Product Requirements Document

> **Dokumen:** PRD\
> **Produk:** IstoriaMed-TL\
> **Fase:** 1 --- Flutter Mobile, Offline-First, Local-Only; Fase 2 ---
> Backend NestJS + PostgreSQL/Neon + Admin Web (mulai v0.3.0)\
> **Status:** Baseline implementasi untuk AI Coding Agent (`/autodev`)\
> **Bahasa dokumen:** Indonesia\
> **Versi dokumen:** 1.1.0 (tambahan Fase 2 v0.3.0)

------------------------------------------------------------------------

## 1. Ringkasan Produk

IstoriaMed-TL adalah aplikasi Rekam Medis Elektronik (RME/EMR) untuk
membantu pasien dan tenaga medis di Timor-Leste mengakses serta mencatat
informasi kesehatan. Fase 1 berfokus sepenuhnya pada aplikasi Flutter
Android yang berjalan **offline-first** dengan SQLite lokal (`sqflite`).
Tidak ada koneksi API, backend, autentikasi server, atau sinkronisasi
cloud pada fase ini.

Aplikasi menyediakan pengalaman pasien untuk melihat identitas medis,
riwayat pemeriksaan, pengingat obat, dan jadwal kontrol. Dokter,
perawat, dan bidan memiliki seluruh fitur pasien serta alur pencatatan
pemeriksaan pasien lain melalui tombol `+`. Sejak v0.2.0 terdapat role
**Admin Rumah Sakit** non-klinis untuk mendaftarkan pasien dan mengelola
operasional (stok obat, jadwal/kehadiran dokter, serta melihat konsultasi
hari ini secara read-only).

Fase 1 adalah prototipe fungsional lokal untuk validasi alur dan UX.
Data dummy, pemindai sidik jari mock, serta role switcher tidak boleh
disalahartikan sebagai identitas atau rekam medis resmi.

## 2. Tujuan, Bukan Tujuan, dan Prinsip

### 2.1 Tujuan

1.  Menyediakan aplikasi Flutter Android yang stabil pada perangkat
    fisik.
2.  Menyimpan data pengguna, pasien, pemeriksaan, resep, dan notifikasi
    di SQLite.
3.  Mendukung penggunaan tanpa internet.
4.  Menyediakan UI Tetum sebagai bahasa default, Português, dan
    Indonesia.
5.  Mengimplementasikan pengalaman pasien dan tenaga medis dengan
    kontrol akses berbasis role.
6.  Mendukung pendaftaran pasien yang tidak memiliki telepon genggam.
7.  Memastikan setiap catatan pemeriksaan memiliki metadata pemeriksa
    dan fasilitas yang tidak dapat diubah melalui UI.
8.  Menyediakan automated tests yang dapat dijalankan oleh subagent
    `@tester`.

### 2.2 Bukan Tujuan Fase 1

-   Backend, REST/GraphQL API, cloud database, login server, OTP, atau
    sinkronisasi.
-   Pendaftaran mandiri sebagai dokter, perawat, atau bidan.
-   Verifikasi lisensi tenaga medis oleh Kementerian Kesehatan.
-   Pemindaian sidik jari sungguhan atau penyimpanan template biometrik.
-   Push notification jarak jauh.
-   Pengiriman resep ke apotek atau integrasi fasilitas kesehatan.
-   Diagnosis otomatis, rekomendasi klinis AI, atau pengganti keputusan
    tenaga medis.
-   Klaim bahwa prototipe lokal telah memenuhi sertifikasi atau regulasi
    RME.

### 2.3 Prinsip Produk

-   **Offline-first:** operasi inti tidak bergantung pada jaringan.
-   **Local-only:** seluruh data fase ini berada di perangkat dan
    database lokal.
-   **Patient-first:** tenaga medis juga dapat menggunakan seluruh fitur
    sebagai pasien.
-   **Least privilege:** role hanya membuka kemampuan sesuai
    kewenangannya.
-   **Auditability:** metadata pemeriksa dicatat otomatis dan immutable
    melalui aplikasi.
-   **Privacy by design:** data kesehatan dan biometrik merupakan data
    sensitif.
-   **Explicit simulation:** semua fitur simulasi diberi label
    DEMO/SIMULASI.

## 3. Pengguna dan Role

  -----------------------------------------------------------------------
  Role internal           Label UI                Hak akses
  ----------------------- ----------------------- -----------------------
  `patient`               Pasien                  Melihat profil sendiri,
                                                  istoria, notifikasi,
                                                  jadwal obat/kontrol

  `doctor`                Dokter                  Semua fitur pasien +
                                                  mencari/mendaftarkan
                                                  pasien + SOAP sesuai
                                                  kewenangan

  `nurse`                 Perawat                 Semua fitur pasien +
                                                  mencari/mendaftarkan
                                                  pasien + mengisi S/O
                                                  dan bagian yang
                                                  diizinkan

  `midwife`               Bidan                   Semua fitur pasien +
                                                  mencari/mendaftarkan
                                                  pasien + mengisi S/O
                                                  dan bagian yang
                                                  diizinkan

  `admin`                 Admin Rumah Sakit       Fitur pasien sendiri +
                                                  mendaftarkan pasien baru +
                                                  mengelola stok obat +
                                                  mengelola jadwal/kehadiran
                                                  dokter + melihat konsultasi
                                                  hari ini (read-only). Tidak
                                                  boleh menulis rekam
                                                  medis/SOAP atau mengakses
                                                  pemeriksaan sebagai tenaga
                                                  medis.
  -----------------------------------------------------------------------

### 3.1 Aturan Role

1.  Tidak boleh ada tombol, halaman, atau endpoint lokal yang
    memungkinkan pengguna mendaftar sendiri sebagai tenaga medis.
2.  Role tenaga medis hanya berasal dari data akun dummy/seeder pada
    fase 1.
3.  `Switch Role` hanya tersedia dalam **Development/Demo Mode**, di tab
    Profil.
4.  Role switcher tidak boleh muncul dalam build release/production.
    Gunakan `kDebugMode` atau konfigurasi build flavor yang eksplisit.
5.  Pergantian role mengganti akun aktif ke akun dummy sesuai role,
    bukan mengubah role pasien menjadi tenaga medis.
6.  Dokter/perawat/bidan tetap memiliki identitas pasien masing-masing
    dan dapat melihat fitur pasien miliknya.
7.  Perawat dan bidan tidak boleh mengisi diagnosis atau membuat
    keputusan resep di luar kebijakan kewenangan yang ditentukan produk.
    Untuk fase ini, field klinis yang tidak berwenang harus
    disembunyikan atau read-only. Jangan mengasumsikan kewenangan klinis
    yang tidak ditentukan.
8.  Admin rumah sakit bukan tenaga medis: tidak memiliki tombol `+`
    pemeriksaan, tidak dapat membuka flow pemeriksaan pasien sebagai
    tenaga medis, dan tidak dapat menulis A/P, resep, atau rekam medis.
9.  Admin rumah sakit hanya dapat mendaftarkan pasien, mengelola stok
    obat, mengelola jadwal & kehadiran dokter, dan melihat konsultasi
    hari ini secara read-only (tanpa tombol edit/hapus rekam medis).
10. Pasien tidak boleh mengakses fitur admin/staf; kapabilitas tersebut
    ditolak oleh `RolePolicy` dan UI.

### 3.2 Matriks Akses

  Fitur                            patient   doctor   nurse   midwife   admin
  ------------------------------- --------- -------- ------- --------- -------
  Home, profil, istoria sendiri       ✓        ✓        ✓        ✓        ✓
  Notifikasi sendiri                  ✓        ✓        ✓        ✓        ✓
  QR identitas demo sendiri           ✓        ✓        ✓        ✓        ✓
  Switch role (debug only)            ✓        ✓        ✓        ✓        ✓
  Cari pasien lain                   ---       ✓        ✓        ✓       ---
  Daftarkan pasien baru              ---       ✓        ✓        ✓        ✓
  Lihat riwayat pasien terpilih      ---       ✓        ✓        ✓       ---
  Isi SOAP                           ---       ✓        ✓        ✓       ---
  Kelola stok obat                   ---      ---      ---      ---       ✓
  Kelola jadwal & kehadiran dokter   ---      ---      ---      ---       ✓
  Lihat konsultasi hari ini          ---      ---      ---      ---       ✓
  Ubah metadata audit                ---      ---      ---      ---      ---
  Hapus pemeriksaan tersimpan        ---      ---      ---      ---      ---

Kewenangan field SOAP ditentukan terpisah: - Dokter: S, O, A, P sesuai
alur prototipe. - Perawat/bidan: S dan O dapat diedit; A/P disembunyikan
atau read-only pada fase 1, kecuali konfigurasi produk yang telah
disetujui secara eksplisit. - Jangan mengizinkan UI mengubah
`examiner_id`, `examiner_name`, `examiner_role`, `facility_name`, atau
`created_at`.

## 4. Platform dan Arsitektur Teknis

### 4.1 Target Platform

-   Flutter stable channel yang tersedia pada mesin developer.
-   Android sebagai target utama; wajib diuji pada perangkat Android
    fisik.
-   Layout responsif untuk ukuran layar ponsel umum.
-   Mode terang dan gelap mengikuti sistem, dengan opsi pilihan jika
    implementasi pengaturan tema ditambahkan.
-   Tidak memerlukan koneksi internet untuk alur inti.

### 4.2 Stack

  -----------------------------------------------------------------------
  Area                                Pilihan
  ----------------------------------- -----------------------------------
  UI                                  Flutter Material 3

  Bahasa                              Dart

  Database lokal                      `sqflite`

  Path database                       `path`

  State management                    Pilih satu pendekatan ringan dan
                                      konsisten (direkomendasikan
                                      Provider atau Riverpod); jangan
                                      mencampur tanpa alasan

  Navigasi                            Pilih satu router (mis.
                                      `go_router`) atau Navigator;
                                      hindari dua sistem paralel

  Biometrik                           `local_auth` hanya untuk demo/mock
                                      pada fase ini

  QR                                  Paket QR yang terawat; QR berisi ID
                                      demo non-sensitif

  Internasionalisasi                  `flutter_localizations` + `intl`
                                      dan ARB

  Testing                             `flutter_test`, unit tests, widget
                                      tests, integration tests

  Lint                                `flutter_lints`
  -----------------------------------------------------------------------

AI Agent harus memeriksa `pubspec.yaml`, struktur folder, dan
implementasi yang sudah ada sebelum menambah dependensi. Jangan
mengganti stack atau menghapus kode yang masih digunakan tanpa bukti dan
persetujuan eksplisit.

### 4.3 Arsitektur Lapisan

Gunakan pemisahan tanggung jawab yang mudah diuji:

``` text
lib/
  app/
    app.dart
    router/
    theme/
    localization/
  core/
    constants/
    errors/
    utils/
    widgets/
  data/
    database/
      app_database.dart
      migrations/
      seed/
    models/
    repositories/
  features/
    home/
    istoria/
    notifications/
    profile/
    patient_search/
    patient_registration/
    examination/
  l10n/
test/
  unit/
  widget/
  integration/
docs/
```

Struktur ini adalah rekomendasi, bukan alasan untuk merombak proyek yang
sudah memiliki struktur konsisten. Repository menjadi satu-satunya jalur
akses data untuk UI. Widget tidak boleh menjalankan SQL langsung.

### 4.4 Aturan Database

-   Database diberi nama stabil, misalnya `istoriamed_tl.db`.
-   Gunakan `PRAGMA foreign_keys = ON`.
-   Gunakan transaksi untuk operasi multi-tabel, terutama simpan
    pemeriksaan + resep + notifikasi.
-   Gunakan parameterized queries, bukan interpolasi SQL.
-   Gunakan `INTEGER` untuk boolean (`0/1`) dan ISO-8601 untuk
    tanggal/waktu.
-   Simpan timestamp dalam UTC ISO-8601; tampilkan sesuai zona waktu
    lokal perangkat.
-   Terapkan foreign key dan indeks pencarian.
-   Versi schema dikelola melalui `version` dan `onUpgrade` dengan
    migration berurutan.
-   Seeder hanya berjalan pada database baru atau melalui perintah reset
    demo yang eksplisit. Jangan memasukkan ulang dummy setiap aplikasi
    dibuka.
-   Jangan menghapus database pengguna secara otomatis saat versi
    aplikasi berubah.

## 5. Navigasi dan Information Architecture

### 5.1 Pasien: 4 Tab

Urutan tab dari kiri ke kanan:

1.  **Beranda**
2.  **Istoria**
3.  **Notifikasi**
4.  **Profil** (paling kanan)

### 5.2 Tenaga Medis: 4 Tab + Tombol Tengah

Empat tab pasien tetap tersedia. Tombol `+` bulat menonjol ditempatkan
di tengah Bottom Navigation Bar dan membuka flow Pemeriksaan Pasien.
Implementasi visual dapat memakai custom bottom navigation dengan lima
slot: Home, Istoria, `+`, Notifikasi, Profil. Tombol `+` bukan tab
permanen yang menggantikan salah satu tab.

Untuk role `patient`, tombol `+` tidak dirender dan empat tab
disejajarkan secara merata.

### 5.3 Perilaku Navigasi

-   Tab mempertahankan state yang wajar saat berpindah.
-   Tombol back Android mengikuti urutan halaman dan tidak keluar dari
    form dengan data belum tersimpan tanpa konfirmasi.
-   Setelah menyimpan pemeriksaan, tampilkan konfirmasi dan opsi kembali
    ke profil pasien/daftar pencarian.
-   Tab Profil selalu berada paling kanan.

## 6. Persyaratan Fungsional

### 6.1 Onboarding Demo dan Akun Aktif

**FR-AUTH-01** Saat database pertama kali dibuat, seed minimal satu akun
staf untuk masing-masing role `admin`, `doctor`, `nurse`, dan `midwife`.
Sejak v0.2.0 seeder tidak lagi mengisi pasien fiktif, medical records,
prescriptions, atau notifications; data pasien/medis mulai kosong dan
diinput melalui admin.

**FR-AUTH-02** Pada instalasi baru, data pasien masih kosong sehingga
akun aktif default adalah akun admin demo. Pilihan role Pasien pada layar
pemilihan role menampilkan pesan jelas bila belum ada akun pasien, dan
baru tersedia setelah admin mendaftarkan pasien.

**FR-AUTH-03** Profil menampilkan label DEMO selama data dummy
digunakan.

**FR-AUTH-04** Switch Role pada debug build mengganti akun aktif ke akun
dummy role terpilih.

**FR-AUTH-05** Tidak tersedia form pendaftaran tenaga medis.

**FR-AUTH-06** Akun aktif disimpan lokal secara konsisten; implementasi
tidak boleh menganggap ini sebagai autentikasi aman untuk penggunaan
produksi.

### 6.2 Beranda

**FR-HOME-01** Tampilkan kartu identitas darurat berisi golongan darah
dan alergi obat.

**FR-HOME-02** Jika golongan darah/alergi tidak diketahui, tampilkan
"Tidak diketahui"/terjemahan setara, bukan nilai kosong yang ambigu.

**FR-HOME-03** Tampilkan jadwal obat hari ini dari resep aktif dan
reminder yang belum selesai.

**FR-HOME-04** Tampilkan jadwal kontrol berikutnya berdasarkan
`next_checkup_date` terdekat yang masih relevan.

**FR-HOME-05** Tampilkan empty state yang informatif jika tidak ada
jadwal.

**FR-HOME-06** Beranda hanya menampilkan data pasien yang sedang aktif,
bukan pasien lain yang terakhir dicari tenaga medis.

### 6.3 Istoria (Riwayat Medis)

**FR-HIST-01** Tampilkan daftar pemeriksaan milik pasien aktif secara
kronologis terbaru ke terlama.

**FR-HIST-02** Setiap item menampilkan tanggal, fasilitas kesehatan,
keluhan utama, diagnosis, obat/resep terkait, dan nama pemeriksa beserta
role.

**FR-HIST-03** Detail pemeriksaan menampilkan bagian SOAP dan tanda
vital yang tersedia.

**FR-HIST-04** Data yang tidak tersedia ditampilkan sebagai "Tidak
dicatat", bukan dibuat-buat.

**FR-HIST-05** Pasien hanya dapat melihat rekam medis yang terhubung
dengan `patient_id` akun aktif.

**FR-HIST-06** Tenaga medis melihat istoria pribadinya pada tab Istoria.
Riwayat pasien lain hanya dibuka dari flow pemeriksaan dan tidak boleh
mencemari tab pribadi.

### 6.4 Notifikasi dan Pengingat

**FR-NOTIF-01** Daftar notifikasi menampilkan pengingat obat dan
kontrol.

**FR-NOTIF-02** Pengingat obat menyediakan aksi "Sudah Diminum".

**FR-NOTIF-03** Menandai obat diminum mengubah status notifikasi menjadi
selesai dan tidak menghapus riwayatnya.

**FR-NOTIF-04** Pengingat kontrol menampilkan tanggal dan fasilitas bila
tersedia.

**FR-NOTIF-05** Jadwal kontrol otomatis dibuat saat pemeriksaan disimpan
dengan `next_checkup_date` terisi.

**FR-NOTIF-06** Pengingat obat dibuat berdasarkan `reminder_times`
resep. Buat notifikasi per waktu pengingat dan tanggal yang relevan;
fase 1 dapat membatasi pembuatan jadwal ke rentang tertentu agar tidak
membuat data tak terbatas. Batas rentang harus menjadi konstanta
terdokumentasi dan diuji.

**FR-NOTIF-07** `scheduled_time` disimpan sebagai timestamp. UI
menampilkan tanggal/waktu lokal.

**FR-NOTIF-08** Jika tidak ada izin notifikasi Android atau notifikasi
lokal belum diimplementasikan, daftar reminder dalam aplikasi tetap
berfungsi dan UI harus menjelaskan bahwa ini adalah pengingat dalam
aplikasi, bukan push notification.

**FR-NOTIF-09** Jangan menandai reminder yang sudah lewat sebagai
selesai secara otomatis.

### 6.5 Profil

**FR-PROF-01** Profil memiliki cover image dan foto profil. Gunakan
placeholder lokal/asset, bukan gambar jaringan yang wajib diunduh.

**FR-PROF-02** Tampilkan badge role untuk tenaga medis (`doctor`,
`nurse`, `midwife`) dan Admin Rumah Sakit (`admin`).

**FR-PROF-03** Tampilkan biodata: nama lengkap, tanggal lahir, jenis
kelamin, município, postu, suku/suco, aldeia, dan nomor telepon bila
ada.

**FR-PROF-04** Tampilkan tombol QR Code dan simulasi sidik jari.

**FR-PROF-05** QR hanya berisi identifier demo acak/non-sensitif. Jangan
memasukkan nama lengkap, tanggal lahir, alergi, diagnosis, atau
informasi kesehatan ke payload QR.

**FR-PROF-06** Simulasi sidik jari menampilkan status demo dan hasil
pencocokan terhadap pasien dummy. Jangan mengklaim bahwa sidik jari asli
telah dipindai atau disimpan.

**FR-PROF-07** Sediakan akses cepat ke ringkasan riwayat medis pasien
aktif.

**FR-PROF-08** Switch Role hanya terlihat pada debug/demo build dan
diberi label "SIMULASI".

### 6.6 Pemeriksaan Pasien

Flow hanya tersedia untuk `doctor`, `nurse`, dan `midwife`.

#### 6.6.1 Identifikasi Pasien

**FR-EXAM-01** Halaman awal menyediakan: - Simulasi pemindaian sidik
jari. - Pencarian manual berdasarkan nama lengkap. - Filter tanggal
lahir/tahun lahir. - Tombol Daftarkan Pasien Baru.

**FR-EXAM-02** Pencarian tidak peka huruf besar/kecil dan mendukung
pencarian parsial nama.

**FR-EXAM-03** Jika beberapa pasien cocok, tampilkan daftar hasil dengan
nama, tanggal lahir/tahun lahir, jenis kelamin, dan ID internal
tersamarkan.

**FR-EXAM-04** Jangan membuka pasien hanya berdasarkan nama jika
hasilnya ambigu. Minta pengguna memilih hasil yang tepat.

**FR-EXAM-05** Biometrik fase 1 adalah mock. Jika `local_auth` dipakai,
gunakan hanya untuk menunjukkan alur autentikasi perangkat, bukan
mengidentifikasi identitas pasien. Identitas pasien mock harus dipilih
dari mapping demo yang jelas.

**FR-EXAM-06** Jangan menyimpan fingerprint mentah, citra sidik jari,
atau template biometrik. `fingerprint_token` hanya boleh berisi token
dummy acak untuk simulasi, dan tidak boleh diperlakukan sebagai
biometrik sebenarnya.

#### 6.6.2 Pendaftaran Pasien Baru

**FR-REG-01** Tenaga medis dapat membuat pasien dari flow pemeriksaan.

**FR-REG-02** Form minimal meminta nama lengkap dan tanggal lahir atau
tahun lahir. Field lain opsional sesuai kebutuhan.

**FR-REG-03** Pasien baru diberi role `patient` secara default.

**FR-REG-04** Pasien tanpa telepon tetap dapat didaftarkan; `phone`
nullable.

**FR-REG-05** Validasi nama wajib, tanggal lahir valid bila diisi, dan
tidak boleh ada tanggal lahir di masa depan.

**FR-REG-06** Pendaftaran dan penyimpanan lokal harus memberikan
konfirmasi sukses. Jika gagal, tampilkan pesan yang dapat
ditindaklanjuti.

**FR-REG-07** Cegah duplikasi secara hati-hati: beri peringatan jika
nama dan tanggal lahir cocok, tetapi jangan menolak otomatis karena
orang berbeda dapat memiliki nama/tanggal lahir sama.

#### 6.6.3 Ringkasan Riwayat Sebelum Pemeriksaan

**FR-EXAM-07** Setelah pasien dipilih, tampilkan ringkasan identitas dan
peringatan alergi yang jelas.

**FR-EXAM-08** Tampilkan riwayat pemeriksaan sebelumnya terbaru,
termasuk nama pemeriksa, role, fasilitas, tanggal, keluhan, dan
diagnosis.

**FR-EXAM-09** Jika alergi tercatat, tampilkan sebagai peringatan yang
mudah terlihat. Jika alergi belum diketahui, bedakan dari "tidak ada
alergi".

### 6.7 Form SOAP

**FR-SOAP-01** Form terdiri dari empat bagian: Subjective, Objective,
Assessment, Plan.

**S --- Subjective** - Keluhan utama (wajib). - Deskripsi tambahan
opsional. - Input teks biasa; jangan menyimpulkan diagnosis dari
keluhan.

**O --- Objective** - Tekanan darah sistolik (mmHg). - Tekanan darah
diastolik (mmHg). - Suhu tubuh (°C). - Berat badan (kg). - Denyut nadi
(bpm). - Semua nilai objektif opsional, tetapi bila diisi harus
tervalidasi dan satuannya terlihat.

**A --- Assessment** - Pilihan cepat: ISPA, Malaria, Tuberkulosis/TB,
Hipertensi, Diabetes, Diare, Demam Berdarah. - Input diagnosis bebas. -
Dokter dapat mengisi bagian ini. - Perawat/bidan: bagian ini
read-only/tersembunyi pada fase 1 sesuai matriks kewenangan. Jangan
membuka akses hanya karena field tersedia di database.

**P --- Plan** - Resep: nama obat, dosis/aturan pakai, frekuensi per
hari, durasi hari, waktu pengingat. - Tanggal kontrol ulang. - Fase 1
menyimpan rencana yang dimasukkan pengguna; aplikasi tidak menghitung
dosis klinis atau memberi rekomendasi obat. - Perawat/bidan tidak
membuat/mengubah resep kecuali ada kebijakan kewenangan yang telah
disetujui; default fase 1 adalah read-only/tersembunyi.

**Validasi minimum:** - Keluhan utama wajib. - Nilai tekanan darah harus
berupa bilangan positif dalam rentang input yang masuk akal; nilai
ekstrem harus memunculkan konfirmasi, bukan koreksi otomatis. - Suhu dan
berat badan harus positif. - Denyut nadi harus bilangan positif. -
Frekuensi per hari dan durasi hari berupa integer positif. - Nama obat
dan dosis wajib bila item resep dibuat. - Tanggal kontrol tidak boleh
lebih awal dari tanggal pemeriksaan. - Validasi mencegah data rusak,
bukan membuat penilaian klinis.

### 6.7.1 Operasional Admin Rumah Sakit (v0.2.0)

**FR-ADMIN-01** Admin rumah sakit dapat mendaftarkan pasien baru dari
halaman Operasional menggunakan form pendaftaran pasien yang sama
(nama, tanggal lahir, biodata opsional, telepon nullable, `birth_year`
diturunkan dari `birth_date`, peringatan duplikasi tanpa auto-merge).
Pasien baru selalu ber-role `patient`.

**FR-ADMIN-02** Admin dapat melihat, menambah, mengedit, menghapus, serta
menambah/mengurangi stok obat pada tabel `medicine_stocks` (nama obat,
jumlah/stok, satuan, batas minimum, `updated_at`). UI wajib menampilkan
indikator stok menipis bila jumlah stok mencapai atau di bawah batas
minimum, bukan hanya mengandalkan warna.

**FR-ADMIN-03** Admin dapat melihat daftar konsultasi yang dibuat pada
tanggal lokal hari ini secara read-only: pasien, dokter/pemeriksa,
waktu, keluhan, diagnosis, dan fasilitas. Tidak ada tombol edit/hapus
rekam medis.

**FR-ADMIN-04** Admin dapat mengelola jadwal dokter pada tabel
`doctor_schedules` (dokter, tanggal, jam mulai/selesai `HH:mm`, status
hadir) serta memfilter tanggal dan jam untuk melihat dokter yang sedang
bertugas beserta status hadir/tidak hadir.

**FR-ADMIN-05** Shell admin memiliki navigasi khusus (Operasional,
Konsultasi Hari Ini, Stok Obat, Jadwal Dokter, Profil) tanpa tombol `+`
pemeriksaan SOAP. Shell pasien dan tenaga medis tidak boleh berubah.

**FR-ADMIN-06** Semua teks UI admin tersedia di Tetum, Português, dan
Indonesia serta memiliki label aksesibilitas.

### 6.8 Audit Trail

**FR-AUDIT-01** Saat pemeriksaan disimpan, aplikasi mengambil metadata
dari akun tenaga medis aktif dan konteks fasilitas akun tersebut.

**FR-AUDIT-02** Metadata berikut wajib disimpan pada
`medical_records`: - `examiner_id` - `examiner_name` - `examiner_role` -
`facility_name` - `created_at`

**FR-AUDIT-03** Metadata tersebut read-only di UI dan tidak dapat diubah
melalui repository update biasa.

**FR-AUDIT-04** Tidak ada fitur edit/hapus pemeriksaan pada fase 1. Jika
koreksi diperlukan untuk demonstrasi, buat catatan koreksi/versi baru
pada fase berikutnya, jangan menimpa catatan asli.

**FR-AUDIT-05** Simpan pemeriksaan, resep, dan notifikasi dalam satu
transaksi database. Jika salah satu operasi gagal, seluruh transaksi
rollback.

**FR-AUDIT-06** Tambahkan test yang membuktikan update biasa tidak dapat
mengubah metadata audit dan delete pemeriksaan ditolak oleh kebijakan
repository.

**Catatan batasan:** SQLite lokal pada perangkat yang dikuasai pengguna
tidak memberikan jaminan audit anti-tamper setara server terpusat.
"Immutable" pada fase ini berarti tidak dapat diedit/dihapus melalui
aplikasi dan repository. Jangan mengiklankannya sebagai audit trail
forensik yang tidak dapat dimanipulasi.

## 7. Model Data dan Relasi

Entitas utama:

-   `users`: pasien dan akun tenaga medis demo.
-   `medical_records`: pemeriksaan yang terkait dengan pasien dan
    pemeriksa.
-   `prescriptions`: item resep yang terkait dengan pemeriksaan dan
    pasien.
-   `notifications`: pengingat obat/kontrol milik pasien.
-   `app_settings`: bahasa, tema, dan akun aktif lokal (disarankan).
-   `medicine_stocks`: stok obat rumah sakit (schema v2).
-   `doctor_schedules`: jadwal & kehadiran dokter (schema v2).
-   `schema_migrations` atau mekanisme `PRAGMA user_version`: versi
    schema.

Relasi: - `users (patient)` 1 --- N `medical_records` melalui
`patient_id`. - `users (medical staff)` 1 --- N `medical_records`
melalui `examiner_id`. - `medical_records` 1 --- N `prescriptions`. -
`users (patient)` 1 --- N `prescriptions`. - `users (patient)` 1 --- N
`notifications`.

Detail kolom, indeks, constraint, dan seeder wajib mengikuti
`SCHEMA.md`.

## 8. Internasionalisasi

Bahasa: - `tet` --- Tetum, default. - `pt` --- Português. - `id` ---
Bahasa Indonesia.

Persyaratan: 1. Semua teks UI berasal dari resource localization, bukan
hardcoded di widget. 2. Locale default `tet` pada instalasi baru. 3.
Pengguna dapat mengganti bahasa langsung dari Profil atau pengaturan
yang mudah ditemukan. 4. Perubahan locale berlaku tanpa restart
aplikasi. 5. Format tanggal, angka, dan satuan mengikuti locale bila
sesuai. 6. Nama obat, nama orang, nama fasilitas, diagnosis yang
diinput, dan isi rekam medis tidak diterjemahkan otomatis. 7. Jangan
menerjemahkan istilah medis dengan terjemahan yang tidak pasti. Gunakan
istilah yang telah ditinjau manusia. 8. Tambahkan test untuk fallback
key yang hilang dan perubahan locale.

## 9. UI/UX dan Aksesibilitas

-   Material 3 dengan desain konsisten.
-   Mode terang dan gelap.
-   Kontras memadai untuk peringatan alergi dan status penting.
-   Touch target ideal minimal 48 dp.
-   Label ikon untuk screen reader.
-   Form memiliki label permanen, validasi inline, dan pesan error yang
    jelas.
-   Empty state, loading state, success state, dan error state wajib.
-   Hindari warna sebagai satu-satunya penanda status.
-   Tanggal ditampilkan dalam format lokal, tetapi disimpan dalam format
    standar.
-   Konfirmasi sebelum meninggalkan form yang memiliki perubahan belum
    disimpan.
-   Jangan menggunakan data kesehatan pasien lain dalam preview akun
    pasien aktif.

## 10. Keamanan, Privasi, dan Batas Penggunaan

1.  Data kesehatan adalah data sensitif. Seeder hanya berisi data
    fiktif.
2.  Jangan menggunakan nama, nomor telepon, tanggal lahir, atau riwayat
    pasien nyata sebagai dummy.
3.  Jangan memasukkan data medis ke log, crash message, analytics, QR,
    atau clipboard.
4.  Jangan menyimpan biometrik mentah.
5.  Jangan mengklaim bahwa local role switcher adalah RBAC aman untuk
    produksi.
6.  Build demo harus menampilkan indikator DEMO.
7.  Database lokal tidak dienkripsi secara default oleh `sqflite`.
    Dokumentasikan risiko ini dan jangan menganggap penyimpanan lokal
    aman untuk data produksi.
8.  Jangan menambahkan akses jaringan atau telemetri tersembunyi.
9.  Sediakan reset database demo hanya di debug build dan beri
    konfirmasi.
10. Sebelum pilot dengan data nyata, diperlukan review keamanan,
    enkripsi at-rest, kebijakan perangkat, kontrol akses yang kuat,
    backup, sinkronisasi aman, audit server-side, persetujuan, serta
    tinjauan hukum/regulasi lokal.

## 11. Kualitas, Kinerja, dan Ketahanan Offline

-   App startup dan perpindahan tab tidak boleh melakukan query berat
    berulang.
-   Gunakan indeks untuk pencarian nama dan query riwayat.
-   Operasi database async; jangan memblokir UI thread.
-   Tampilkan error yang ramah jika database gagal dibuka.
-   Migrasi database harus diuji dari versi sebelumnya.
-   Aplikasi harus tetap bisa dibuka dalam airplane mode.
-   Semua alur utama harus berfungsi tanpa permission internet.
-   Tidak ada placeholder tombol yang terlihat aktif tetapi tidak
    melakukan apa pun.

## 12. Kriteria Penerimaan Global

Rilis fase 1 tidak dianggap selesai sampai:

1.  `flutter pub get` berhasil.
2.  `flutter analyze` menghasilkan **0 error**; warning/info harus
    ditinjau dan tidak boleh ditutupi dengan ignore massal.
3.  `flutter test` lulus.
4.  Integration test mencakup alur pasien dan tenaga medis.
5.  Aplikasi berhasil dijalankan di Android emulator dan minimal satu
    perangkat Android fisik.
6.  Aplikasi dapat dibuka dan digunakan dalam airplane mode.
7.  Database tetap konsisten setelah force close dan dibuka kembali.
8.  Tidak ada role registration untuk tenaga medis.
9.  Tidak ada fitur edit/hapus catatan pemeriksaan.
10. Bahasa Tetum, Português, Indonesia dapat diganti tanpa restart.
11. Akun staf seed ditandai DEMO dan fiktif; tidak ada pasien/medis
    fiktif yang di-seed. Pasien baru dibuat oleh admin atau tenaga medis.

## 13. Strategi Testing

### Unit Test

-   Model serialization/parsing.
-   Repository CRUD yang diizinkan.
-   Validasi field pasien dan SOAP.
-   Role capability policy.
-   Pembentukan jadwal reminder.
-   Format tanggal dan localization fallback.
-   Kebijakan audit metadata immutable.

### Widget Test

-   Empat tab pasien.
-   Lima slot navigasi tenaga medis dengan tombol tengah.
-   Profil dan role badge.
-   Role switcher hanya pada debug build.
-   Peringatan alergi.
-   Form pasien baru.
-   Form SOAP sesuai role.
-   Status notifikasi selesai.

### Integration/E2E Test

1.  Fresh install → database dibuat → seeder berjalan satu kali → akun
    staf demo (admin/dokter/perawat/bidan) tersedia, data pasien/medis
    kosong, akun admin aktif.
2.  Pasien membuka Home, Istoria, Notifikasi, Profil.
3.  Ganti Tetum → Português → Indonesia tanpa restart.
4.  Role switch ke dokter → tombol `+` muncul.
5.  Cari pasien berdasarkan nama dan tahun lahir → pilih pasien → lihat
    alergi dan riwayat.
6.  Daftarkan pasien baru tanpa nomor telepon.
7.  Simpan pemeriksaan dokter → record, resep, dan reminder tersimpan.
8.  Pastikan metadata audit sesuai akun dokter dan tidak dapat diedit.
9.  Switch ke perawat → S/O dapat diisi; A/P sesuai pembatasan role.
10. Tandai pengingat obat sudah diminum → status tersimpan setelah app
    dibuka ulang.
11. Force close/reopen dan verifikasi data tetap ada.
12. Jalankan seluruh alur tanpa koneksi internet.

## 14. Instruksi Wajib untuk AI Coding Agent (`/autodev`)

### 14.1 Sebelum Mengubah Kode

1.  Baca seluruh `PRD.md`, `ROADMAP.md`, dan `SCHEMA.md`.
2.  Inspeksi struktur proyek, `pubspec.yaml`, source code, tests, git
    status, dan versi Flutter/Dart.
3.  Identifikasi fitur yang sudah ada. Kode dan UI proyek saat ini
    adalah source of truth.
4.  Jangan menghapus atau menghidupkan kembali workflow yang sudah
    dihapus.
5.  Buat ringkasan kondisi proyek, risiko, dan rencana perubahan sebelum
    implementasi.
6.  Jika proyek sudah memiliki keputusan arsitektur yang valid,
    pertahankan kecuali bertentangan langsung dengan persyaratan produk.

### 14.2 Cara Eksekusi

-   Kerjakan satu item roadmap dalam satu waktu.
-   Jangan melompati versi atau menandai checklist selesai sebelum
    implementasi dan test benar-benar lulus.
-   Buat test bersamaan dengan fitur, bukan di akhir.
-   Jalankan `dart format .`, `flutter analyze`, dan `flutter test`
    setelah perubahan relevan.
-   Tambahkan integration test untuk alur E2E yang disebut pada roadmap.
-   Perbaiki akar masalah; jangan menyembunyikan error dengan `dynamic`,
    `!`, `ignore_for_file`, atau catch-all.
-   Jangan menambah dependensi tanpa alasan, pemeriksaan kompatibilitas,
    dan pembaruan dokumentasi.
-   Jangan membuat backend/API atau koneksi jaringan pada fase ini.
-   Jangan memasukkan data nyata atau kredensial.
-   Update `ROADMAP.md` dan `docs/` sesuai hasil aktual.
-   Setiap versi harus memiliki catatan perubahan dan bukti test.

### 14.3 Definition of Done per Versi

Sebuah versi hanya boleh dicentang jika: - Implementasi sesuai
acceptance criteria versi tersebut. - Tidak ada regression pada fitur
versi sebelumnya. - `flutter analyze` lulus tanpa error. -
`flutter test` lulus. - Integration/E2E test yang ditentukan lulus atau
keterbatasan environment dicatat secara eksplisit. - UI diuji pada
ukuran layar Android yang relevan. - Dokumentasi dan checklist
diperbarui. - Tidak ada pekerjaan yang diklaim selesai berdasarkan
mockup atau kode yang belum dijalankan.

## 15. Risiko dan Keputusan Terbuka

  -----------------------------------------------------------------------
  Risiko                              Mitigasi fase 1
  ----------------------------------- -----------------------------------
  Data lokal hilang saat perangkat    Tegaskan status demo; backup/sync
  rusak                               di fase berikutnya

  Data kesehatan terlihat pihak lain  Jangan gunakan data nyata;
                                      dokumentasikan belum
                                      production-ready

  Sidik jari dianggap identitas resmi Label mock, tidak simpan biometrik
                                      mentah

  Role switcher disalahgunakan        Hanya debug/demo build

  Kewenangan klinis tidak jelas       Perawat/bidan default hanya S/O;
                                      A/P dibatasi

  Reminder tidak muncul saat app      In-app reminder terlebih dahulu;
  tertutup                            local notification hanya jika
                                      diimplementasikan dan diuji

  Duplikasi pasien                    Peringatan duplikasi, bukan
                                      auto-merge

  Migrasi merusak data                Migration berurutan + migration
                                      tests
  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 16. Fase 2 --- Backend, Panel Admin Web, dan Integrasi (v0.3.0+)

Bagian ini memperluas PRD fase 1 tanpa menghapus persyaratan fase 1. Sejak
**v0.3.0** repo dipecah menjadi monorepo: `frontend/` (aplikasi Flutter
yang sudah ada dipindahkan dengan `git mv`), `backend/` (NestJS +
PostgreSQL/Neon + Prisma), `admin-web/` (React + Vite), dan `docs/` tetap di
root repo.

### 16.1 Ruang Lingkup v0.3.0 (selesai di milestone ini)

-   **Backend NestJS + PostgreSQL/Neon + Prisma**: schema `users`,
    `facilities`, `patients`, `medical_records` (SOAP + audit metadata,
    append-only), `prescriptions` multi-item, `notifications`,
    `medicine_stocks`, `doctor_schedules`, `refresh_tokens`, `audit_logs`.
    Kredensial database dan secret hanya dari environment (`.env.example`
    disediakan; tidak ada secret yang di-commit). Jika kredensial Neon belum
    tersedia di environment, pengembangan/verifikasi lokal memakai
    PostgreSQL via Docker.
-   **Autentikasi**: register publik hanya membuat role `PATIENT` + profil
    pasien; login dengan email atau username + password; password di-hash
    bcrypt; JWT access & refresh token dengan rotasi/revoke; endpoint
    `/auth/me`; tidak ada registrasi publik untuk role staf/admin.
-   **Role**: `PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`, `HOSPITAL_ADMIN`,
    `SUPER_ADMIN`.
    -   `SUPER_ADMIN` (admin pusat/kementerian) membuat/mengelola fasilitas,
        admin RS, dan tenaga medis, serta assign/ubah role dan fasilitas.
    -   `HOSPITAL_ADMIN` mengelola pasien di fasilitasnya, stok obat, jadwal
        & kehadiran dokter, melihat konsultasi hari ini (read-only), serta
        jumlah/daftar pasien fasilitasnya.
    -   Hanya admin (`HOSPITAL_ADMIN`/`SUPER_ADMIN`) yang boleh membuat
        pasien baru via panel admin; `DOCTOR`/`NURSE`/`MIDWIFE` ditolak.
    -   `DOCTOR`/`NURSE`/`MIDWIFE` menulis rekam medis di fasilitasnya;
        perawat/bidan hanya S/O (A/P dan resep ditolak).
-   **Endpoint REST**: `auth`, `users`, `facilities`, `patients` (termasuk
    `stats` dan `today-consultations`), `medical-records` (tanpa update/delete
    dan tanpa endpoint hapus), `prescriptions`, `notifications`,
    `medicine-stocks` (CRUD + adjust), `doctor-schedules` (CRUD + filter
    tanggal/jam/kehadiran), `sync` (`pull`/`push`), `health`.
    Dilengkapi validasi DTO `class-validator`, guard RBAC, facility scoping,
    CORS, rate limit dasar, Swagger/OpenAPI di `/docs`.
-   **Fondasi offline sync**: field `clientId`/`updatedAt`/`deletedAt`/
    `syncVersion` pada resource utama; `POST /sync/pull` inkremental dan
    `POST /sync/push` batch transaksional-idempotent, aman per role dan
    fasilitas, serta append-only untuk rekam medis/resep.
-   **Panel admin web minimum** (`admin-web/`): login admin, dashboard jumlah
    pasien, daftar + tambah pasien, daftar pengguna + assign/ubah role
    (khusus `SUPER_ADMIN`), konsultasi hari ini read-only, stok obat,
    jadwal/kehadiran dokter.
-   **Pengujian**: Jest/Supertest untuk auth, RBAC, pendaftaran pasien
    admin-only, konsultasi hari ini, stok, jadwal, sync, dan penolakan lintas
    role/fasilitas; verifikasi build/test/migrate/seed backend, build/lint
    admin-web, serta `dart format .`, `flutter analyze`, `flutter test` dari
    `frontend/`.

### 16.2 Bukan Ruang Lingkup v0.3.0 (dijadwalkan v0.3.1)

-   Integrasi aplikasi Flutter dengan API (base URL, penyimpanan token
    aman, layar login/register/logout).
-   Penerapan admin-only patient registration di UI APK.
-   Sinkronisasi offline-first klien gaya WhatsApp (outbox lokal, push batch,
    pull inkremental, resolusi konflik, indikator sinkronisasi) di Flutter.
-   Push notification jarak jauh, enkripsi at-rest/enkripsi kolom, verifikasi
    lisensi medis, atau sertifikasi regulasi klinis.

Detail arsitektur, cara menjalankan, dan status integrasi v0.3.0 vs v0.3.1
ada di `docs/BACKEND_ARCHITECTURE.md` dan `docs/releases/v0.3.0.md`.

------------------------------------------------------------------------

**Catatan rilis:** Fase 1 adalah prototipe lokal untuk validasi produk.
Fase 2 (v0.3.0) menambahkan backend dan panel admin sebagai fondasi, namun
integrasi Flutter baru dijadwalkan v0.3.1. Jangan deploy sebagai sistem
klinis aktif atau memasukkan data pasien nyata sebelum persyaratan keamanan,
legal, operasional, dan klinis ditinjau serta disetujui.
