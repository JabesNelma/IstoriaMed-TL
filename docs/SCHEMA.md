# IstoriaMed-TL --- SQLite Schema dan Demo Seeder

> **Fase:** 1 --- Flutter lokal, offline-first\
> **Database:** SQLite melalui `sqflite`\
> **Schema awal:** Version 1\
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

## 4. SQLite Migration

-   `PRAGMA user_version = 1` menandakan schema awal.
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
6.  Default active account adalah `demo-patient-001`.
7.  Akun dokter/perawat/bidan adalah akun terpisah, bukan mengubah role
    pasien.
8.  Jangan menggunakan nomor telepon nyata. Gunakan nomor placeholder
    yang jelas tidak untuk dihubungi atau biarkan NULL.
9.  `fingerprint_token` hanya token dummy seperti
    `demo-fingerprint-patient-001`.
10. Data demo tidak boleh dipakai untuk keputusan klinis.

### 5.2 Seed Users

Contoh tanggal dan timestamp berikut adalah data simulasi statis.
Implementasi boleh membuat timestamp relatif terhadap waktu seed agar
jadwal "hari ini" tetap relevan. Jangan mengubah timestamp pemeriksaan
lama menjadi waktu sekarang.

  -------------------------------------------------------------------------------------------
  ID                   Nama       Role       Tanggal      Gol. darah Alergi       Fasilitas
                       fiktif                lahir                                
  -------------------- ---------- ---------- ------------ ---------- ------------ -----------
  `demo-patient-001`   Maria da   patient    1998-04-12   O+         Penicillin   ---
                       Costa Demo                                    (demo)       

  `demo-patient-002`   Domingos   patient    1954-09-03   A+         NULL (belum  ---
                       Freitas                                       diketahui)   
                       Demo                                                       

  `demo-patient-003`   Ana Soares patient    2005-02-20   NULL       Tidak ada    ---
                       Demo                                          alergi yang  
                                                                     diketahui    
                                                                     (demo)       

  `demo-doctor-001`    Dr. Rui    doctor     1985-06-10   A+         NULL         HNGV Dili
                       Martins                                                    
                       Demo                                                       

  `demo-nurse-001`     Nurse      nurse      1990-01-18   O+         NULL         Sentru
                       Isabel                                                     Saúde
                       Guterres                                                   Formosa
                       Demo                                                       

  `demo-midwife-001`   Midwife    midwife    1988-11-22   B+         NULL         Sentru
                       Teresa                                                     Saúde
                       Amaral                                                     Formosa
                       Demo                                                       
  -------------------------------------------------------------------------------------------

`municipality`, `postu`, `suco`, dan `aldeia` dapat diisi dengan lokasi
fiktif yang diberi suffix `Demo`, atau dibiarkan NULL. Jangan
menyiratkan bahwa data lokasi merupakan alamat orang nyata.

### 5.3 Seed Medical Records

Gunakan contoh berikut sebagai data fiktif:

  ----------------------------------------------------------------------------------------------------------------------------
  ID                  Patient              Examiner            Facility   Keluhan      Diagnosis    Created
  ------------------- -------------------- ------------------- ---------- ------------ ------------ --------------------------
  `demo-record-001`   `demo-patient-001`   `demo-doctor-001`   HNGV Dili  Demam dan    ISPA (demo)  2026-12-10T02:00:00.000Z
                                                                          batuk sejak               
                                                                          dua hari                  

  `demo-record-002`   `demo-patient-001`   `demo-nurse-001`    Sentru     Kontrol dan  Hipertensi   2026-12-14T01:30:00.000Z
                                                               Saúde      pemantauan   (riwayat     
                                                               Formosa    tekanan      demo)        
                                                                          darah                     

  `demo-record-003`   `demo-patient-002`   `demo-doctor-001`   HNGV Dili  Demam dan    Malaria      2026-12-12T03:00:00.000Z
                                                                          lemas        (demo)       
  ----------------------------------------------------------------------------------------------------------------------------

Untuk tiap record, simpan metadata snapshot: - `examiner_name` sama
dengan nama akun pada waktu pemeriksaan. - `examiner_role` sama dengan
role pemeriksa. - `facility_name` sama dengan fasilitas pemeriksa. -
`created_at` adalah timestamp UTC. - `subjective` berisi keluhan
fiktif. - Tanda vital boleh diisi nilai simulasi yang masuk akal, tetapi
tampilkan indikator DEMO.

### 5.4 Seed Prescriptions

  ---------------------------------------------------------------------------------------------------------------------------------------
  ID              Medical record      Patient              Medicine      Dosage        Frequency   Duration Reminder times
  --------------- ------------------- -------------------- ------------- ----------- ----------- ---------- -----------------------------
  `demo-rx-001`   `demo-record-001`   `demo-patient-001`   Paracetamol   Sesuai                3          3 `["07:00","13:00","19:00"]`
                                                           (demo)        instruksi                          
                                                                         demo                               

  `demo-rx-002`   `demo-record-002`   `demo-patient-001`   Amlodipine    Sesuai                1          7 `["08:00"]`
                                                           (demo)        instruksi                          
                                                                         demo                               
  ---------------------------------------------------------------------------------------------------------------------------------------

**Peringatan:** Seed resep hanyalah data demonstrasi untuk menguji UI
dan reminder. Jangan jadikan dosis atau durasi contoh sebagai
rekomendasi pengobatan. Dalam aplikasi, tampilkan label "Data simulasi".

### 5.5 Seed Notifications

Seeder sebaiknya membuat reminder relatif terhadap tanggal seed agar
Home dan Notifikasi memiliki item "hari ini". Contoh data logis:

-   Medication reminder untuk `demo-rx-001` pada tiga waktu yang
    ditentukan.
-   Medication reminder untuk `demo-rx-002` pada satu waktu.
-   Checkup reminder yang terkait dengan `demo-record-002` atau record
    demo yang memiliki `next_checkup_date`.
-   Satu notifikasi lama dengan `is_completed = 1` untuk menguji status
    selesai.

Contoh payload: - `type = medication`, `prescription_id = demo-rx-001`,
`medical_record_id = demo-record-001`. - `type = checkup`,
`prescription_id = NULL`, `medical_record_id = demo-record-002`.

Jangan membuat reminder tak terbatas. Tetapkan horizon pembuatan
reminder (misalnya 7 hari ke depan) sebagai konstanta dan
dokumentasikan. Cegah duplikasi dengan pemeriksaan kombinasi user,
prescription, type, dan scheduled_time sebelum insert; untuk skala
berikutnya, tambahkan unique index yang sesuai setelah memeriksa
kebutuhan migration.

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

Jika schema berubah: 1. Naikkan `PRAGMA user_version`. 2. Tambahkan
migration baru, jangan mengedit migration lama yang sudah dirilis. 3.
Buat test upgrade dari schema sebelumnya. 4. Pastikan foreign key dan
indeks tetap benar. 5. Jangan drop kolom/tabel yang berisi data tanpa
rencana migrasi. 6. Update dokumen ini dan catatan rilis.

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

**Status:** Schema dan seeder ini adalah baseline simulasi fase 1, bukan
rancangan final untuk penyimpanan rekam medis pasien nyata.
