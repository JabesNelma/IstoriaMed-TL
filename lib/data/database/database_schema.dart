/// Definisi schema SQLite version 1 untuk IstoriaMed-TL.
///
/// Statement di file ini harus tetap sinkron dengan `docs/SCHEMA.md` bagian 3.
/// Migration berikutnya ditambahkan sebagai file terpisah dan tidak mengubah
/// statement v1 yang sudah dirilis.
abstract final class DatabaseSchema {
  static const int version = 1;

  static const String usersTable = 'users';
  static const String medicalRecordsTable = 'medical_records';
  static const String prescriptionsTable = 'prescriptions';
  static const String notificationsTable = 'notifications';
  static const String appSettingsTable = 'app_settings';

  static const List<String> tableNames = <String>[
    usersTable,
    medicalRecordsTable,
    prescriptionsTable,
    notificationsTable,
    appSettingsTable,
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
  static List<String> get createStatements => <String>[
    ...createTableStatements,
    ...createIndexStatements,
  ];
}
