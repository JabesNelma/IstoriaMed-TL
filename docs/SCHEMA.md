# IstoriaMed-TL --- SQLite Schema dan Demo Seeder

> **Fase:** 1 --- Flutter lokal, offline-first\
> **Database:** SQLite melalui `sqflite`\
> **Schema awal:** Version 1 (baseline) → **Version 2** (v0.2.0: role admin + operasional admin)\
> **Data:** Fiktif untuk simulasi, bukan data pasien nyata

------------------------------------------------------------------------

## 1. Konvensi Database

-   Nama database: `istoriamed_tl.db`.
-   `PRAGMA foreign_keys = ON` wajib diaktifkan pada setiap koneksi.
-   `id` menggunakan UUID string yang dibuat aplikasi. Jangan memakai
    nomor urut yang mudah ditebak sebagai identifier publik.
-   Tanggal disimpan sebagai `YYYY-MM-DD`.
-   Timestamp disimpan sebagai ISO-8601 UTC, contoh
    `2026-12-16T08:30:00.000Z`.
-   Boolean disimpan sebagai `INTEGER` bernilai `0` atau `1`.
-   Nilai yang tidak diketahui disimpan `NULL`, bukan string `"unknown"`
    kecuali memang merupakan nilai enum eksplisit.
-   UI harus membedakan `NULL` (belum diketahui/belum dicatat) dari
    nilai klinis negatif.
-   Jangan menyimpan foto sidik jari atau biometric template.
-   `fingerprint_token` hanya token acak dummy untuk simulasi dan tidak
    boleh menjadi bukti identitas.
-   Gunakan query parameterized dan transaksi.

## 2. Relasi

``` text
users
  ├──< medical_records (patient_id)
  ├──< medical_records (examiner_id)
  ├──< prescriptions (patient_id)
  └──< notifications (user_id)

medical_records
  └──< prescriptions (medical_record_id)
```

`medical_records.patient_id` menunjuk pasien.
`medical_records.examiner_id` menunjuk akun tenaga medis yang mencatat
pemeriksaan. Kedua relasi mengarah ke `users`, tetapi role harus
divalidasi pada service/repository.

## 3. SQL Schema Version 1

### 3.1 `users`

Menyimpan pasien dan akun tenaga medis demo. Kolom biodata klinis dapat
bernilai NULL.

``` sql
CREATE TABLE users (
  id TEXT PRIMARY KEY NOT NULL,
  full_name TEXT NOT NULL,
  birth_date TEXT,
  birth_year INTEGER,
  gender TEXT CHECK (gender IN ('male', 'female', 'other', 'unknown')),
  blood_type TEXT CHECK (
    blood_type IS NULL OR
    blood_type IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')
  ),
  allergies TEXT,
  municipality TEXT,
  postu TEXT,
  suco TEXT,
  aldeia TEXT,
  phone TEXT,
  fingerprint_token TEXT UNIQUE,
  role TEXT NOT NULL CHECK (role IN ('patient', 'doctor', 'nurse', 'midwife')),
  medical_license_no TEXT,
  facility_name TEXT,
  is_demo INTEGER NOT NULL DEFAULT 0 CHECK (is_demo IN (0, 1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  CHECK (birth_year IS NULL OR (birth_year >= 1900 AND birth_year <= 2200)),
  CHECK (birth_date IS NULL OR length(birth_date) = 10)
);

CREATE INDEX idx_users_full_name ON users(full_name COLLATE NOCASE);
CREATE INDEX idx_users_birth_date ON users(birth_date);
CREATE INDEX idx_users_birth_year ON users(birth_year);
CREATE INDEX idx_users_role ON users(role);
```

**Catatan:** - `birth_year` ditambahkan untuk pasien yang hanya
mengetahui tahun lahir. Jika `birth_date` tersedia, `birth_year` dapat
diisi dari tanggal tersebut. - `allergies` adalah teks ringkasan fase 1.
Untuk fase berikutnya, pertimbangkan tabel alergi terstruktur. - `postu`
ditambahkan karena persyaratan biodata menyebut
Município/Postu/Suco/Aldeia. - `medical_license_no` hanya untuk akun
tenaga medis demo. Tidak diverifikasi pada fase 1. - `fingerprint_token`
harus berupa token acak demo, bukan hash dari sidik jari asli.

### 3.2 `medical_records`

``` sql
CREATE TABLE medical_records (
  id TEXT PRIMARY KEY NOT NULL,
  patient_id TEXT NOT NULL,
  examiner_id TEXT NOT NULL,
  examiner_name TEXT NOT NULL,
  examiner_role TEXT NOT NULL CHECK (examiner_role IN ('doctor', 'nurse', 'midwife')),
  facility_name TEXT NOT NULL,
  subjective TEXT NOT NULL,
  blood_pressure_systolic INTEGER,
  blood_pressure_diastolic INTEGER,
  temperature REAL,
  weight REAL,
  pulse INTEGER,
  assessment_diagnosis TEXT,
  treatment_plan TEXT,
  next_checkup_date TEXT,
  created_at TEXT NOT NULL,
  FOREIGN KEY (patient_id) REFERENCES users(id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  FOREIGN KEY (examiner_id) REFERENCES users(id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CHECK (blood_pressure_systolic IS NULL OR blood_pressure_systolic > 0),
  CHECK (blood_pressure_diastolic IS NULL OR blood_pressure_diastolic > 0),
  CHECK (temperature IS NULL OR temperature > 0),
  CHECK (weight IS NULL OR weight > 0),
  CHECK (pulse IS NULL OR pulse > 0)
);

CREATE INDEX idx_records_patient_created
  ON medical_records(patient_id, created_at DESC);

CREATE INDEX idx_records_examiner_created
  ON medical_records(examiner_id, created_at DESC);

CREATE INDEX idx_records_next_checkup
  ON medical_records(next_checkup_date);
```

**Audit policy:** - `examiner_id`, `examiner_name`, `examiner_role`,
`facility_name`, dan `created_at` diisi dari akun aktif dan waktu sistem
ketika insert. - Jangan pernah mengambil nilai metadata audit dari input
form. - Tidak menyediakan repository method untuk mengubah atau
menghapus pemeriksaan. - Untuk defense-in-depth pada fase lokal,
repository dapat memakai update statement yang hanya menyebut kolom
klinis yang memang boleh dikoreksi (namun PRD fase 1 menetapkan tidak
ada edit sama sekali). - Trigger SQLite dapat ditambahkan untuk menolak
UPDATE/DELETE, tetapi migration dan test harus memastikan kebijakan ini
tidak menghalangi reset database demo yang eksplisit pada debug build.
Jika trigger dipakai, reset dilakukan dengan drop/recreate database
khusus debug, bukan delete record satu per satu.

### 3.3 `prescriptions`

Satu pemeriksaan dapat memiliki beberapa item resep.

``` sql
CREATE TABLE prescriptions (
  id TEXT PRIMARY KEY NOT NULL,
  medical_record_id TEXT NOT NULL,
  patient_id TEXT NOT NULL,
  medicine_name TEXT NOT NULL,
  dosage TEXT NOT NULL,
  frequency_per_day INTEGER NOT NULL,
  duration_days INTEGER NOT NULL,
  reminder_times TEXT,
  start_date TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  FOREIGN KEY (patient_id) REFERENCES users(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CHECK (frequency_per_day > 0),
  CHECK (duration_days > 0)
);

CREATE INDEX idx_prescriptions_patient ON prescriptions(patient_id);
CREATE INDEX idx_prescriptions_record ON prescriptions(medical_record_id);
CREATE INDEX idx_prescriptions_start_date ON prescriptions(start_date);
```

`reminder_times` disimpan sebagai JSON array string waktu lokal,
misalnya:

``` json
["07:00", "13:00", "19:00"]
```

Validasi aplikasi wajib memastikan setiap elemen mengikuti format
`HH:mm`. `frequency_per_day` tidak otomatis menentukan jam; jam reminder
berasal dari input eksplisit. Bila `reminder_times` kosong, jangan
membuat notifikasi obat otomatis.

### 3.4 `notifications`

``` sql
CREATE TABLE notifications (
  id TEXT PRIMARY KEY NOT NULL,
  user_id TEXT NOT NULL,
  prescription_id TEXT,
  medical_record_id TEXT,
  type TEXT NOT NULL CHECK (type IN ('medication', 'checkup')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  scheduled_time TEXT NOT NULL,
  is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
  completed_at TEXT,
  created_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  FOREIGN KEY (prescription_id) REFERENCES prescriptions(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE INDEX idx_notifications_user_schedule
  ON notifications(user_id, scheduled_time);

CREATE INDEX idx_notifications_user_status
  ON notifications(user_id, is_completed, scheduled_time);

CREATE INDEX idx_notifications_type
  ON notifications(type);
```

-   Reminder obat sebaiknya mengisi `prescription_id`.
-   Reminder kontrol mengisi `medical_record_id`.
-   `completed_at` diisi saat pengguna menandai reminder selesai.
-   Menandai selesai tidak menghapus notifikasi.
-   `is_completed = 0` berarti belum selesai, bukan bukti bahwa pasien
    belum mengonsumsi obat.

### 3.5 `app_settings` (disarankan)

Tabel ini menyimpan preferensi aplikasi dan akun demo aktif. Jangan
menyimpan password atau token autentikasi karena fase 1 tidak memiliki
autentikasi server.

``` sql
CREATE TABLE app_settings (
  setting_key TEXT PRIMARY KEY NOT NULL,
  setting_value TEXT,
  updated_at TEXT NOT NULL
);
```

Key yang disarankan: - `active_user_id` - `locale` (default `tet`) -
`theme_mode` (`system`, `light`, `dark`) - `demo_mode` (`true`/`false`)

Gunakan SharedPreferences hanya jika sudah dipilih sebagai standar
proyek. Jangan menyimpan setting yang sama di dua tempat tanpa alasan.

### 3.6 Schema Version 2 (v0.2.0)

Migration v1 → v2 diimplementasikan di
`lib/data/database/migrations/migration_v2.dart` dan dijalankan berurutan
oleh `SchemaMigrator` (`DatabaseSchema.version = 2`). Migration:

-   me-rebuild tabel `users` agar CHECK `role` menerima nilai `admin`
    (`role IN ('patient', 'doctor', 'nurse', 'midwife', 'admin')`), lalu
    membuat ulang index `idx_users_*`; seluruh baris lama disalin utuh;
-   menambahkan tabel dan index operasional admin.

``` sql
CREATE TABLE medicine_stocks (
  id TEXT PRIMARY KEY NOT NULL,
  medicine_name TEXT NOT NULL,
  quantity INTEGER NOT NULL CHECK (quantity >= 0),
  unit TEXT NOT NULL,
  minimum_quantity INTEGER NOT NULL DEFAULT 0 CHECK (minimum_quantity >= 0),
  updated_at TEXT NOT NULL
);

CREATE INDEX idx_medicine_stocks_name
  ON medicine_stocks(medicine_name COLLATE NOCASE);

CREATE TABLE doctor_schedules (
  id TEXT PRIMARY KEY NOT NULL,
  doctor_id TEXT NOT NULL,
  schedule_date TEXT NOT NULL,
  start_time TEXT NOT NULL CHECK (
    length(start_time) = 5 AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
  ),
  end_time TEXT NOT NULL CHECK (
    length(end_time) = 5 AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
  ),
  is_present INTEGER NOT NULL DEFAULT 0 CHECK (is_present IN (0, 1)),
  updated_at TEXT NOT NULL,
  FOREIGN KEY (doctor_id) REFERENCES users(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CHECK (length(schedule_date) = 10),
  CHECK (start_time < end_time),
  UNIQUE (doctor_id, schedule_date, start_time)
);

CREATE INDEX idx_doctor_schedules_date
  ON doctor_schedules(schedule_date, start_time);
CREATE INDEX idx_doctor_schedules_doctor_date
  ON doctor_schedules(doctor_id, schedule_date);
```

`doctor_schedules` hanya boleh menunjuk akun dengan role `doctor`
(divalidasi repository). Rentang jadwal aktif pada filter jam memakai
`[start_time, end_time)`.

### 3.7 Schema Version 3 (v0.3.1 — sinkronisasi offline-first)

Schema v3 menambahkan metadata sinkronisasi pada tabel yang disinkronkan
(`users`, `medical_records`, `prescriptions`, `notifications`,
`medicine_stocks`, `doctor_schedules`) dan tabel antrean lokal
`sync_outbox`. Migration `migration_v3.dart` memakai `ALTER TABLE ADD COLUMN`
sehingga database v1/v2 lama tetap aman dan data dipertahankan; baris lama
mendapat `sync_status = 'synced'`, `client_id = id`, serta `updated_at` diisi
dari `created_at` bila sebelumnya belum ada.

Kolom tambahan pada tabel sinkronisasi:

- `client_id TEXT` — ID lokal yang dikirim sebagai `clientId` ke `/sync`
  (default diisi `id`).
- `remote_id TEXT` — ID baris di backend setelah push/pull.
- `sync_status TEXT NOT NULL DEFAULT 'synced'` — `pending` (belum/tengah
  sinkron), `synced` (sudah tersinkron), atau `failed` (ditolak server).
- `sync_version INTEGER NOT NULL DEFAULT 0` — versi sinkronisasi dari server.
- `deleted_at TEXT` — tombstone soft-delete; query daftar memfilter
  `deleted_at IS NULL`.
- `updated_at TEXT` — timestamp ISO-8601 UTC untuk perubahan lokal
  (ditambahkan pada `medical_records`, `prescriptions`, `notifications`).

``` sql
CREATE TABLE sync_outbox (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  resource TEXT NOT NULL,
  client_id TEXT NOT NULL,
  operation TEXT NOT NULL DEFAULT 'upsert',
  payload TEXT,
  updated_at TEXT NOT NULL,
  attempts INTEGER NOT NULL DEFAULT 0,
  last_error TEXT,
  created_at TEXT NOT NULL,
  UNIQUE (resource, client_id)
);
CREATE INDEX idx_sync_outbox_resource ON sync_outbox(resource, id);
```

Penulisan data lokal (pasien admin, pemeriksaan/resep/notifikasi, stok obat,
jadwal dokter, perubahan notifikasi) menulis ke SQLite dan `sync_outbox`
dalam transaksi yang sama. UI menampilkan status `pending` (ikon jam),
`synced` (centang dua biru), atau `failed` (ikon error + detail).

## 4. SQLite Migration

-   `PRAGMA user_version = 1` menandakan schema awal; `user_version = 2`
    menambahkan role admin dan tabel operasional admin.
-   Sebelum upgrade, `AppDatabase` menonaktifkan sementara
    `foreign_keys` agar rebuild tabel `users` tidak melanggar FK tabel
    anak, lalu mengaktifkannya kembali di `onOpen` dan memverifikasi
    `PRAGMA foreign_key_check`.
-   `onCreate` membuat semua tabel dan indeks dalam transaksi.
-   `onUpgrade` menjalankan migration berurutan berdasarkan versi lama
    dan baru.
-   Jangan drop database pada upgrade normal.
-   Seeder berjalan setelah schema berhasil dibuat.
-   Tambahkan migration test yang membuat database versi lama,
    menjalankan upgrade, lalu memverifikasi data lama tetap ada.

Contoh kerangka:

``` dart
Future<void> onConfigure(Database db) async {
  await db.execute('PRAGMA foreign_keys = ON');
}

Future<void> onCreate(Database db, int version) async {
  await db.transaction((txn) async {
    // Execute CREATE TABLE and CREATE INDEX statements here.
  });
}

Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
  // Apply ordered migrations: if (oldVersion < 2) { ... }
}
```

Pastikan `foreign_keys` aktif pada koneksi yang digunakan `sqflite`,
bukan hanya pada koneksi test yang berbeda.

## 5. Demo Seeder

### 5.1 Aturan Seeder

1.  Hanya berjalan jika database baru dan belum memiliki seed marker.
2.  Seluruh data menggunakan nama dan informasi fiktif.
3.  Setiap row demo memiliki `is_demo = 1` pada tabel users.
4.  Seed dilakukan dalam satu transaksi.
5.  Seeder idempotent: menjalankan ulang tidak membuat duplikasi.
6.  Sejak v0.2.0 default active account adalah `demo-admin-001`
    (akun admin demo). Seeder tidak lagi mengisi pasien fiktif, medical
    records, prescriptions, atau notifications; data pasien/medis mulai
    kosong dan diinput lewat halaman admin.
7.  Akun staf (`admin`, `doctor`, `nurse`, `midwife`) adalah akun
    terpisah, bukan mengubah role pasien. Akun staf demo tetap
    disediakan minimal untuk role selection dan pengujian.
8.  Jangan menggunakan nomor telepon nyata. Gunakan nomor placeholder
    yang jelas tidak untuk dihubungi atau biarkan NULL.
9.  `fingerprint_token` hanya token dummy seperti
    `demo-fingerprint-patient-001`.
10. Data demo tidak boleh dipakai untuk keputusan klinis.

### 5.2 Seed Users (v0.2.0)

Seeder hanya membuat empat akun staf fiktif:

  -------------------------------------------------------------------------------------------
  ID                  Nama fiktif                  Role      Fasilitas
  ------------------- ---------------------------- --------- -------------------------------
  `demo-admin-001`    Admin Rumah Sakit Demo       admin     HNGV Dili
  `demo-doctor-001`   Dr. Rui Martins Demo         doctor    HNGV Dili
  `demo-nurse-001`    Nurse Isabel Guterres Demo   nurse     Sentru Saúde Formosa
  `demo-midwife-001`  Midwife Teresa Amaral Demo   midwife   Sentru Saúde Formosa
  -------------------------------------------------------------------------------------------

Semua akun memakai `is_demo = 1`, biodata/lokasi fiktif, dan
`fingerprint_token` dummy. Admin tidak memiliki lisensi medis. Seed marker
versi diperbarui ke `2`.

### 5.3 Data Pasien dan Medis

-   **Tidak ada** seed pasien, `medical_records`, `prescriptions`, atau
    `notifications` sejak v0.2.0.
-   Pasien baru dibuat melalui halaman admin (atau flow pemeriksaan tenaga
    medis) dan selalu ber-role `patient`.
-   Fixture pasien/pemeriksaan fiktif untuk kebutuhan unit/integration test
    berada di `test/helpers/demo_fixtures.dart` dan tidak dipanggil aplikasi.
-   Stok obat (`medicine_stocks`) dan jadwal dokter (`doctor_schedules`)
    juga mulai kosong dan diisi admin.

## 6. Query Penting

### 6.1 Profil pasien aktif

``` sql
SELECT id, full_name, birth_date, birth_year, gender, blood_type,
       allergies, municipality, postu, suco, aldeia, phone, role
FROM users
WHERE id = ? AND role = 'patient';
```

Jika akun aktif adalah tenaga medis, fitur pasien menampilkan profil
pasien milik akun tenaga medis itu hanya jika akun tersebut memang
memiliki patient profile yang terpisah. Untuk desain fase 1 yang
sederhana, akun tenaga medis dapat memiliki `users` row role tenaga
medis dan data klinis pasien pribadi belum tersedia. **Jangan**
menampilkan data pasien lain sebagai data pribadinya. Jika kebutuhan
pasien-pribadi tenaga medis harus diuji, buat relasi akun-persona pada
migration berikutnya, bukan mengubah role akun tenaga medis secara
diam-diam.

### 6.2 Istoria pasien

``` sql
SELECT
  mr.id, mr.patient_id, mr.subjective, mr.blood_pressure_systolic,
  mr.blood_pressure_diastolic, mr.temperature, mr.weight, mr.pulse,
  mr.assessment_diagnosis, mr.treatment_plan, mr.next_checkup_date,
  mr.examiner_name, mr.examiner_role, mr.facility_name, mr.created_at
FROM medical_records mr
WHERE mr.patient_id = ?
ORDER BY mr.created_at DESC;
```

### 6.3 Resep untuk satu pemeriksaan

``` sql
SELECT *
FROM prescriptions
WHERE medical_record_id = ?
ORDER BY created_at ASC;
```

### 6.4 Notifikasi belum selesai

``` sql
SELECT *
FROM notifications
WHERE user_id = ? AND is_completed = 0
ORDER BY scheduled_time ASC;
```

### 6.5 Pencarian pasien

``` sql
SELECT id, full_name, birth_date, birth_year, gender, blood_type, allergies
FROM users
WHERE role = 'patient'
  AND full_name LIKE ? COLLATE NOCASE
  AND (? IS NULL OR birth_date = ? OR birth_year = ?)
ORDER BY full_name COLLATE NOCASE
LIMIT 50;
```

Bangun pola pencarian di Dart (`%nama%`) dan gunakan parameter binding.
Jika filter tahun lahir dipakai, sesuaikan query agar pencocokan tahun
dari `birth_date` juga benar.

## 7. Transaksi Simpan Pemeriksaan

Urutan operasi yang disarankan dalam satu transaksi:

1.  Validasi role pemeriksa dan pasien target.
2.  Buat `medical_records` dengan metadata audit diambil dari akun
    tenaga medis aktif.
3.  Buat semua `prescriptions` yang diizinkan role.
4.  Buat notification kontrol bila `next_checkup_date` tersedia.
5.  Buat reminder obat sesuai `reminder_times` dan horizon jadwal yang
    ditentukan.
6.  Commit transaksi.

Jika langkah mana pun gagal, rollback seluruh transaksi. Jangan
menampilkan sukses sebelum commit berhasil.

## 8. Kebijakan Penghapusan dan Reset Demo

-   Tidak ada fungsi hapus pemeriksaan pada UI.
-   Foreign key `RESTRICT` mencegah penghapusan user/record yang masih
    direferensikan.
-   Reset demo hanya tersedia pada debug build dengan dialog konfirmasi.
-   Reset demo boleh menghapus dan membuat ulang database lokal karena
    data seluruhnya dummy.
-   Jangan gunakan reset demo pada release build atau database yang
    berisi data non-demo.
-   Seeder normal tidak boleh menjalankan reset.

## 9. Migration Berikutnya

Jika schema berubah: 1. Naikkan `PRAGMA user_version` (saat ini `3`). 2.
Tambahkan migration baru, jangan mengedit migration lama yang sudah
dirilis. 3. Buat test upgrade dari schema sebelumnya (lihat
`test/integration/migration_test.dart` untuk v1 → v2 → v3). 4. Pastikan
foreign key dan indeks tetap benar. 5. Jangan drop kolom/tabel yang
berisi data tanpa rencana migrasi. 6. Update dokumen ini dan catatan
rilis.

## 10. Catatan Desain yang Perlu Diputuskan Sebelum Data Nyata

1.  **Identitas ganda tenaga medis sebagai pasien:** kebutuhan
    menyatakan tenaga medis juga pasien. Model satu `users.role` tidak
    cukup untuk merepresentasikan satu orang dengan dua persona
    sekaligus. Fase 1 dapat memakai akun dummy terpisah; sebelum
    produksi, ubah menjadi model identity + role assignments/patient
    profile.
2.  **Alergi terstruktur:** field teks sederhana cukup untuk demo, tidak
    cukup untuk clinical decision support.
3.  **Obat dan dosis:** tidak ada master obat atau validasi formularium
    pada fase ini.
4.  **Notifikasi background:** tabel reminder tidak menjamin notifikasi
    Android muncul saat aplikasi tertutup. Perlu plugin local
    notifications dan pengujian izin/background pada fase berikutnya.
5.  **Audit anti-tamper:** SQLite lokal dapat dimodifikasi oleh
    pemilik/perangkat yang dikompromikan. Audit produksi perlu
    server-side append-only log.
6.  **Enkripsi dan backup:** belum tersedia dalam baseline `sqflite`;
    wajib ditinjau sebelum data nyata.

------------------------------------------------------------------------

## 11. Backend PostgreSQL Schema (v0.3.0 / Fase 2)

Sejak v0.3.0 repo memiliki backend NestJS di `backend/` dengan database
**PostgreSQL (Neon)** melalui **Prisma ORM**. Schema SQLite di atas tetap
menjadi sumber kebenaran aplikasi Flutter fase 1 sampai integrasi v0.3.1.
Schema backend didefinisikan di `backend/prisma/schema.prisma` dan migration
Prisma di `backend/prisma/migrations/`.

### 11.1 Tabel Backend

-   `Facility`: fasilitas kesehatan (`id`, `name`, `code` unik, alamat,
    município, telepon, field sync).
-   `User`: akun autentikasi (`email` unik, `username` unik, `passwordHash`
    bcrypt, `fullName`, `role`, `facilityId`, lisensi medis, `isActive`,
    field sync).
-   `Patient`: profil pasien (`userId` opsional untuk akun hasil register
    publik, `facilityId`, biodata, `birthDate`/`birthYear`,
    `fingerprintToken`, field sync). Pasien yang dibuat admin bisa tanpa akun
    login.
-   `MedicalRecord`: SOAP + tanda vital + audit metadata (`examinerId`,
    `examinerName`, `examinerRole`, `facilityId`, `facilityName`,
    `createdAt`) dan `nextCheckupDate`; append-only (tanpa update/delete).
-   `Prescription`: multi-item per `MedicalRecord`, `reminderTimes` JSON
    array `HH:mm`.
-   `Notification`: `MEDICATION`/`CHECKUP`, terhubung ke pasien, opsional
    pengguna/resep/rekam medis, status `isCompleted`/`completedAt`.
-   `MedicineStock`: stok obat per fasilitas (`quantity`,
    `minimumQuantity`, `unit`).
-   `DoctorSchedule`: jadwal & kehadiran dokter per fasilitas
    (`scheduleDate`, `startTime`, `endTime`, `isPresent`); hanya untuk role
    `DOCTOR` pada fasilitas yang sama.
-   `RefreshToken`: hash SHA-256 refresh token, `expiresAt`, `revokedAt`.
-   `AuditLog`: catatan aksi mutasi (`actorId`, `facilityId`, `action`,
    `resource`, `resourceId`, `metadata`, `createdAt`).

### 11.2 Enum Role Backend

`PATIENT`, `DOCTOR`, `NURSE`, `MIDWIFE`, `HOSPITAL_ADMIN`, `SUPER_ADMIN`.

Pemetaan dengan role Flutter fase 1:

-   `PATIENT` ↔ `patient`
-   `DOCTOR` ↔ `doctor`
-   `NURSE` ↔ `nurse`
-   `MIDWIFE` ↔ `midwife`
-   `HOSPITAL_ADMIN` ↔ `admin` (Admin Rumah Sakit)
-   `SUPER_ADMIN` ↔ `admin` (shell admin yang sama di Flutter; role server
    disimpan di sesi `serverRole` untuk otorisasi API).

### 11.3 Field Sinkronisasi Offline-First

Resource utama backend (`Patient`, `MedicalRecord`, `Prescription`,
`Notification`, `MedicineStock`, `DoctorSchedule`) dan resource baca `users`
(daftar staf fasilitas tanpa hash password) memiliki:

-   `clientId String? @unique` — ID unik buatan klien untuk idempotensi sync.
-   `updatedAt DateTime @updatedAt` — kursor pull inkremental.
-   `deletedAt DateTime?` — soft delete/tombstone untuk pull.
-   `syncVersion Int @default(1)` — increment setiap mutasi.

Endpoint `POST /sync/pull` dan `POST /sync/push` (batch transaksional,
idempotent, facility-scoped) didokumentasikan di
`docs/BACKEND_ARCHITECTURE.md`. Klien Flutter v0.3.1 memakai `clientId`,
`serverId` opsional (fallback untuk baris server yang belum punya
`clientId`), outbox lokal, cursor `updatedAt` di `app_settings.sync_cursor`,
dan tombol sinkronisasi manual di AppBar.

### 11.4 Seed Backend

`backend/prisma/seed.ts`:

-   `SUPER_ADMIN_*` dari environment (wajib; tidak ada secret hardcoded).
-   `SEED_DEV_STAFF=true` (opsional, development) membuat fasilitas demo dan
    akun `HOSPITAL_ADMIN`, `DOCTOR`, `NURSE`, `MIDWIFE` dengan password dari
    `SEED_DEV_STAFF_PASSWORD`.
-   Seed tidak membuat pasien/medis fiktif; pasien dibuat lewat API admin
    atau register publik.

------------------------------------------------------------------------

**Status:** Schema SQLite dan seeder fase 1 adalah baseline simulasi; schema
backend v0.3.0 adalah fondasi PostgreSQL/Neon untuk pengembangan berikutnya,
bukan rancangan final untuk penyimpanan rekam medis pasien nyata.
