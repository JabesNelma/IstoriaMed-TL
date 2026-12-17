/// Definisi schema SQLite version 1 untuk IstoriaMed-TL.
///
/// Statement di file ini harus tetap sinkron dengan `docs/SCHEMA.md` bagian 3.
/// Migration berikutnya ditambahkan sebagai file terpisah dan tidak mengubah
/// statement v1 yang sudah dirilis.
abstract final class DatabaseSchema {
  /// Versi schema aktif. Nilai `1` adalah baseline fase 1; `2` menambahkan
  /// role admin dan tabel operasional admin.
  static const int version = 3;

  static const int baselineVersion = 1;

  static const String usersTable = 'users';
  static const String medicalRecordsTable = 'medical_records';
  static const String prescriptionsTable = 'prescriptions';
  static const String notificationsTable = 'notifications';
  static const String appSettingsTable = 'app_settings';
  static const String medicineStocksTable = 'medicine_stocks';
  static const String doctorSchedulesTable = 'doctor_schedules';
  static const String syncOutboxTable = 'sync_outbox';

  static const List<String> tableNames = <String>[
    usersTable,
    medicalRecordsTable,
    prescriptionsTable,
    notificationsTable,
    appSettingsTable,
    medicineStocksTable,
    doctorSchedulesTable,
    syncOutboxTable,
  ];

  /// Tabel yang memiliki kolom metadata sinkronisasi sejak schema v3.
  static const List<String> syncableTables = <String>[
    usersTable,
    medicalRecordsTable,
    prescriptionsTable,
    notificationsTable,
    medicineStocksTable,
    doctorSchedulesTable,
  ];

  static const List<String> createTableStatements = <String>[
    '''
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
)''',
    '''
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
)''',
    '''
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
)''',
    '''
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
)''',
    '''
CREATE TABLE app_settings (
  setting_key TEXT PRIMARY KEY NOT NULL,
  setting_value TEXT,
  updated_at TEXT NOT NULL
)''',
  ];

  static const List<String> createIndexStatements = <String>[
    'CREATE INDEX idx_users_full_name ON users(full_name COLLATE NOCASE)',
    'CREATE INDEX idx_users_birth_date ON users(birth_date)',
    'CREATE INDEX idx_users_birth_year ON users(birth_year)',
    'CREATE INDEX idx_users_role ON users(role)',
    '''
CREATE INDEX idx_records_patient_created
  ON medical_records(patient_id, created_at DESC)''',
    '''
CREATE INDEX idx_records_examiner_created
  ON medical_records(examiner_id, created_at DESC)''',
    'CREATE INDEX idx_records_next_checkup ON medical_records(next_checkup_date)',
    'CREATE INDEX idx_prescriptions_patient ON prescriptions(patient_id)',
    'CREATE INDEX idx_prescriptions_record ON prescriptions(medical_record_id)',
    'CREATE INDEX idx_prescriptions_start_date ON prescriptions(start_date)',
    '''
CREATE INDEX idx_notifications_user_schedule
  ON notifications(user_id, scheduled_time)''',
    '''
CREATE INDEX idx_notifications_user_status
  ON notifications(user_id, is_completed, scheduled_time)''',
    'CREATE INDEX idx_notifications_type ON notifications(type)',
  ];

  /// Seluruh statement pembuatan schema v1 dalam urutan eksekusi.
  ///
  /// Statement v1 dipertahankan apa adanya untuk migration dari database lama.
  /// Pembuatan database baru menjalankan v1 lalu migration berurutan hingga
  /// [version].
  static List<String> get createStatements => <String>[
    ...createTableStatements,
    ...createIndexStatements,
  ];

  /// Statement tambahan schema v2 (di luar rebuild tabel `users`).
  static const List<String> v2CreateStatements = <String>[
    '''
CREATE TABLE IF NOT EXISTS medicine_stocks (
  id TEXT PRIMARY KEY NOT NULL,
  medicine_name TEXT NOT NULL,
  quantity INTEGER NOT NULL CHECK (quantity >= 0),
  unit TEXT NOT NULL,
  minimum_quantity INTEGER NOT NULL DEFAULT 0 CHECK (minimum_quantity >= 0),
  updated_at TEXT NOT NULL
)''',
    '''
CREATE TABLE IF NOT EXISTS doctor_schedules (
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
)''',
    'CREATE INDEX IF NOT EXISTS idx_medicine_stocks_name '
        'ON medicine_stocks(medicine_name COLLATE NOCASE)',
    'CREATE INDEX IF NOT EXISTS idx_doctor_schedules_date '
        'ON doctor_schedules(schedule_date, start_time)',
    'CREATE INDEX IF NOT EXISTS idx_doctor_schedules_doctor_date '
        'ON doctor_schedules(doctor_id, schedule_date)',
  ];

  /// Statement tambahan schema v3: metadata sinkronisasi + outbox lokal.
  static const List<String> v3CreateStatements = <String>[
    '''
CREATE TABLE IF NOT EXISTS sync_outbox (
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
)''',
    'CREATE INDEX IF NOT EXISTS idx_sync_outbox_resource '
        'ON sync_outbox(resource, id)',
  ];

  /// Daftar kolom tabel `users` versi 2 untuk rebuild table pada migration.
  static const List<String> userColumns = <String>[
    'id',
    'full_name',
    'birth_date',
    'birth_year',
    'gender',
    'blood_type',
    'allergies',
    'municipality',
    'postu',
    'suco',
    'aldeia',
    'phone',
    'fingerprint_token',
    'role',
    'medical_license_no',
    'facility_name',
    'is_demo',
    'created_at',
    'updated_at',
  ];
}
