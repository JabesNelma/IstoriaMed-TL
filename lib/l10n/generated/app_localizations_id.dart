// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get tabHome => 'Beranda';

  @override
  String get tabIstoria => 'Istoria';

  @override
  String get tabNotifications => 'Notifikasi';

  @override
  String get tabProfile => 'Profil';

  @override
  String get loadingData => 'Memuat data';

  @override
  String get errorTitle => 'Terjadi kesalahan';

  @override
  String get retry => 'Coba lagi';

  @override
  String get cancel => 'Batal';

  @override
  String get close => 'Tutup';

  @override
  String get save => 'Simpan';

  @override
  String get saving => 'Menyimpan...';

  @override
  String get finish => 'Selesai';

  @override
  String get notRecorded => 'Tidak dicatat';

  @override
  String get notFilled => 'Tidak diisi';

  @override
  String get unknown => 'Tidak diketahui';

  @override
  String get accessDeniedTitle => 'Akses ditolak';

  @override
  String get demoIndicatorSemantics => 'Indikator mode demo';

  @override
  String get languageTitle => 'Bahasa';

  @override
  String get languageTet => 'Tetum';

  @override
  String get languagePt => 'Português';

  @override
  String get languageId => 'Bahasa Indonesia';

  @override
  String get rolePatient => 'Pasien';

  @override
  String get roleDoctor => 'Dokter';

  @override
  String get roleNurse => 'Perawat';

  @override
  String get roleMidwife => 'Bidan';

  @override
  String get genderMale => 'Laki-laki';

  @override
  String get genderFemale => 'Perempuan';

  @override
  String get genderOther => 'Lainnya';

  @override
  String get genderUnknown => 'Tidak diketahui';

  @override
  String get shellPlaceholderMessage =>
      'Fondasi aplikasi rekam medis lokal offline-first.';

  @override
  String get loadingActiveAccount => 'Memuat akun aktif...';

  @override
  String get activeAccountLoadError =>
      'Akun aktif gagal dimuat dari database lokal.';

  @override
  String get noActiveAccount => 'Belum ada akun aktif yang dapat ditampilkan.';

  @override
  String get homeSemantics => 'Halaman Beranda';

  @override
  String get homeTitle => 'Beranda';

  @override
  String get homeNotLoadedMessage =>
      'Akun aktif belum dimuat. Jalankan aplikasi dari main agar ringkasan Beranda pasien dapat ditampilkan.';

  @override
  String get homeLoadingSummary => 'Memuat ringkasan Beranda...';

  @override
  String get homeSummaryError =>
      'Ringkasan Beranda gagal dimuat dari database lokal.';

  @override
  String get emergencyCardTitle => 'Kartu Identitas Darurat';

  @override
  String get bloodTypeLabel => 'Golongan Darah';

  @override
  String get allergyLabel => 'Alergi';

  @override
  String get allergyWarningTitle => 'Peringatan Alergi';

  @override
  String get allergyUnknownCaption =>
      'Belum ada catatan alergi untuk akun ini.';

  @override
  String get allergyNoneCaption => 'Tidak ada alergi yang tercatat.';

  @override
  String get allergyRecordedCaption =>
      'Verifikasi alergi sebelum memberikan obat.';

  @override
  String allergyPanelSemantics(String heading, String value, String caption) {
    return '$heading: $value. $caption';
  }

  @override
  String get medScheduleTitle => 'Jadwal Obat Hari Ini';

  @override
  String get medScheduleAllDone =>
      'Semua pengingat obat hari ini sudah selesai.';

  @override
  String get medScheduleEmpty => 'Tidak ada jadwal obat hari ini.';

  @override
  String get nextCheckupTitle => 'Jadwal Kontrol Berikutnya';

  @override
  String get nextCheckupEmpty => 'Belum ada jadwal kontrol berikutnya.';

  @override
  String get istoriaSemantics => 'Halaman Istoria';

  @override
  String get istoriaTitle => 'Istoria';

  @override
  String get istoriaNotLoadedMessage =>
      'Akun aktif belum dimuat. Jalankan aplikasi dari main agar riwayat pemeriksaan pribadi dapat ditampilkan.';

  @override
  String get istoriaLoading => 'Memuat riwayat pemeriksaan...';

  @override
  String get istoriaError =>
      'Riwayat pemeriksaan gagal dimuat dari database lokal.';

  @override
  String get istoriaEmptyTitle => 'Belum ada riwayat pemeriksaan';

  @override
  String get istoriaEmptyMessage =>
      'Pemeriksaan yang tercatat untuk akun ini akan muncul di sini dari yang terbaru ke yang terlama.';

  @override
  String get istoriaSelfTitle => 'Istoria Pribadi';

  @override
  String istoriaCount(int count) {
    return '$count pemeriksaan • terbaru ke terlama';
  }

  @override
  String get istoriaActiveOnly =>
      'Hanya pemeriksaan milik akun aktif yang ditampilkan.';

  @override
  String get istoriaDetailTitle => 'Detail Pemeriksaan';

  @override
  String get istoriaRecordCardTitle => 'Catatan Pemeriksaan';

  @override
  String get istoriaRecordDemoNote => 'Data simulasi (DEMO) — hanya baca.';

  @override
  String get fieldDate => 'Tanggal';

  @override
  String get fieldFacility => 'Fasilitas';

  @override
  String get fieldExaminer => 'Pemeriksa';

  @override
  String get fieldChiefComplaint => 'Keluhan Utama';

  @override
  String get fieldSystolic => 'Tekanan Darah Sistolik';

  @override
  String get fieldDiastolic => 'Tekanan Darah Diastolik';

  @override
  String get fieldTemperature => 'Suhu Tubuh';

  @override
  String get fieldWeight => 'Berat Badan';

  @override
  String get fieldPulse => 'Denyut Nadi';

  @override
  String get fieldDiagnosis => 'Diagnosis';

  @override
  String get fieldTreatmentPlan => 'Rencana Penanganan';

  @override
  String get fieldNextCheckup => 'Kontrol Berikutnya';

  @override
  String get medicationsTitle => 'Obat / Resep';

  @override
  String get istoriaReadOnlyNote =>
      'Catatan pemeriksaan bersifat read-only. Metadata pemeriksa dan isi SOAP tidak dapat diubah atau dihapus dari layar ini.';

  @override
  String prescriptionDosage(String dosage) {
    return 'Dosis/aturan pakai: $dosage';
  }

  @override
  String prescriptionFrequency(String frequency) {
    return 'Frekuensi: $frequency';
  }

  @override
  String prescriptionDuration(String duration) {
    return 'Durasi: $duration';
  }

  @override
  String prescriptionReminderTimes(String times) {
    return 'Waktu pengingat: $times';
  }

  @override
  String frequencyPerDay(int count) {
    return '$count kali per hari';
  }

  @override
  String durationDays(int count) {
    return '$count hari';
  }

  @override
  String istoriaDiagnosisLine(String diagnosis) {
    return 'Diagnosis: $diagnosis';
  }

  @override
  String istoriaMedicationLine(String medications) {
    return 'Obat: $medications';
  }

  @override
  String istoriaExaminerLine(String name, String role) {
    return 'Pemeriksa: $name ($role)';
  }

  @override
  String get openExamDetailSemantics => 'Buka detail pemeriksaan';

  @override
  String get notificationsSemantics => 'Halaman Notifikasi';

  @override
  String get notificationsHeaderTitle => 'Notifikasi & Pengingat';

  @override
  String get notificationsNotLoadedMessage =>
      'Akun aktif belum dimuat. Jalankan aplikasi dari main agar pengingat dalam aplikasi dapat ditampilkan.';

  @override
  String get notificationsLoading => 'Memuat pengingat...';

  @override
  String get notificationsError =>
      'Pengingat gagal dimuat dari database lokal.';

  @override
  String get notificationsEmptyTitle => 'Belum ada pengingat';

  @override
  String get notificationsEmptyMessage =>
      'Pengingat dalam aplikasi (bukan push notification) untuk obat dan jadwal kontrol akan muncul di sini setelah resep atau jadwal kontrol tercatat.';

  @override
  String notificationsSummary(int pending, int completed) {
    return '$pending belum selesai • $completed selesai';
  }

  @override
  String get notificationsInAppNotice =>
      'Pengingat dalam aplikasi, bukan push notification. Pengingat yang sudah lewat tidak ditandai selesai otomatis.';

  @override
  String get notificationTypeMedication => 'Pengingat Obat';

  @override
  String get notificationTypeCheckup => 'Pengingat Kontrol';

  @override
  String get notificationStatusCompleted => 'Selesai';

  @override
  String get notificationStatusPending => 'Belum selesai';

  @override
  String notificationCompletedAt(String value) {
    return 'Selesai pada $value';
  }

  @override
  String get markTaken => 'Sudah Diminum';

  @override
  String get markTakenSuccess => 'Pengingat obat ditandai sudah diminum.';

  @override
  String get markTakenError =>
      'Gagal memperbarui status pengingat. Silakan coba lagi.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileNotLoadedMessage =>
      'Akun aktif belum dimuat. Jalankan aplikasi dari main agar profil demo dapat ditampilkan.';

  @override
  String get profileQrButton => 'QR Code';

  @override
  String get profileFingerprintButton => 'Sidik Jari';

  @override
  String get profileRoleSummaryPatient =>
      'Fitur pasien: profil, istoria pribadi, dan notifikasi.';

  @override
  String get profileRoleSummaryDoctor =>
      'Tenaga medis: fitur pasien + pemeriksaan, SOAP, dan resep.';

  @override
  String get profileRoleSummaryNurse =>
      'Tenaga medis: fitur pasien + pemeriksaan dengan S/O.';

  @override
  String get profileRoleSummaryMidwife =>
      'Tenaga medis: fitur pasien + pemeriksaan dengan S/O.';

  @override
  String get profileRoleSwitcherTitle => 'Switch Role (SIMULASI)';

  @override
  String profileRoleSwitcherNotice(String role) {
    return 'Hanya tersedia pada build debug/demo. Role aktif saat ini: $role.';
  }

  @override
  String get profileRoleSwitcherButton => 'Ganti Akun Demo';

  @override
  String roleSwitchSuccess(String role) {
    return 'Akun demo aktif: $role';
  }

  @override
  String get roleSwitchError => 'Gagal mengganti akun demo. Silakan coba lagi.';

  @override
  String get profileDemoResetTitle => 'Reset Data Demo (SIMULASI)';

  @override
  String get profileDemoResetNotice =>
      'Hanya tersedia pada build debug/demo. Seluruh data lokal akan diganti dengan data seed fiktif.';

  @override
  String get profileDemoResetButton => 'Reset Data Demo';

  @override
  String get demoResetConfirmTitle => 'Reset data demo?';

  @override
  String get demoResetConfirmMessage =>
      'Data pasien, pemeriksaan, resep, notifikasi, dan preferensi lokal akan dihapus dan diganti dengan seed demo fiktif. Tindakan ini tidak dapat dibatalkan.';

  @override
  String get demoResetConfirmAction => 'Reset';

  @override
  String get demoResetSuccess => 'Data demo berhasil direset ke seed fiktif.';

  @override
  String get demoResetError => 'Gagal mereset data demo. Silakan coba lagi.';

  @override
  String get demoResetInProgress => 'Mereset data demo...';

  @override
  String get profileHistoryTitle => 'Ringkasan Riwayat Medis';

  @override
  String get profileHistoryLoading => 'Memuat ringkasan riwayat...';

  @override
  String get profileHistoryError => 'Ringkasan riwayat gagal dimuat.';

  @override
  String get profileHistoryEmpty =>
      'Belum ada riwayat pemeriksaan untuk akun ini.';

  @override
  String profileHistoryCount(int count) {
    return '$count pemeriksaan tersimpan';
  }

  @override
  String profileHistoryLast(String dateTime) {
    return 'Terakhir: $dateTime';
  }

  @override
  String get profileViewIstoria => 'Lihat Istoria';

  @override
  String get profileCoverSemantics => 'Gambar sampul profil placeholder lokal';

  @override
  String get profileAvatarSemantics => 'Foto profil placeholder lokal';

  @override
  String roleBadgeSemantics(String role) {
    return 'Badge role $role';
  }

  @override
  String get qrDialogTitle => 'QR Identitas';

  @override
  String get qrDialogNote =>
      'Hanya berisi identifier demo acak non-sensitif. Tidak memuat nama, tanggal lahir, alergi, diagnosis, atau data kesehatan lain.';

  @override
  String get qrSemantics => 'QR identifier demo non-sensitif';

  @override
  String get fingerprintDialogTitle => 'Verifikasi Sidik Jari';

  @override
  String get fingerprintSimulationNote =>
      'Gunakan sensor sidik jari perangkat. Gambar/template biometrik tidak disimpan; hanya token dummy yang dipetakan ke pasien demo. Fallback simulasi tersedia berlabel SIMULASI.';

  @override
  String get runningSimulation => 'Menjalankan simulasi...';

  @override
  String get runSimulation => 'Jalankan Simulasi';

  @override
  String get simulationFailed =>
      'Simulasi gagal dijalankan. Silakan coba lagi.';

  @override
  String get repeatSimulation => 'Ulangi Simulasi';

  @override
  String get noDemoPatientMatch =>
      'Tidak ada pasien demo yang cocok dengan simulasi ini.';

  @override
  String get matchedDemoPatient => 'Cocok dengan pasien demo:';

  @override
  String get simulationStatusDummy =>
      'Status: SIMULASI (dummy, bukan identitas resmi)';

  @override
  String get roleSwitcherDialogTitle => 'Switch Role';

  @override
  String get roleSwitcherDialogNote =>
      'SIMULASI — memilih role akan mengganti akun aktif ke akun dummy role tersebut. Role akun tidak diubah.';

  @override
  String get roleSelectionTitle => 'Pilih Role Demo';

  @override
  String get roleSelectionSubtitle =>
      'Gunakan aplikasi dengan akun dummy untuk role yang dipilih.';

  @override
  String get roleSelectionDemoLabel => 'DEMO / SIMULASI';

  @override
  String get roleSelectionDemoNote =>
      'SIMULASI — Semua data dan akun bersifat fiktif. Memilih role akan mengganti akun aktif ke akun dummy role tersebut; role akun tidak diubah.';

  @override
  String get roleSelectionContinue => 'Lanjutkan';

  @override
  String get roleSelectionContinuing => 'Mengaktifkan akun...';

  @override
  String get roleSelectionError =>
      'Gagal mengganti akun demo. Silakan coba lagi.';

  @override
  String roleSelectionOptionSemantics(String role, String summary) {
    return '$role: $summary';
  }

  @override
  String roleSelectionSelectedSemantics(String role) {
    return 'Role $role dipilih';
  }

  @override
  String get biodataTitle => 'Biodata';

  @override
  String get biodataFullName => 'Nama lengkap';

  @override
  String get biodataBirthDate => 'Tanggal lahir';

  @override
  String get biodataGender => 'Jenis kelamin';

  @override
  String get biodataMunicipality => 'Município';

  @override
  String get biodataPostu => 'Postu';

  @override
  String get biodataSuco => 'Suco';

  @override
  String get biodataAldeia => 'Aldeia';

  @override
  String get biodataPhone => 'Nomor telepon';

  @override
  String get patientSearchTitle => 'Pemeriksaan Pasien';

  @override
  String get examinationTitle => 'Pemeriksaan Pasien';

  @override
  String get examinationDeniedMessage =>
      'Pemeriksaan pasien hanya tersedia untuk dokter, perawat, dan bidan.';

  @override
  String get patientSearchDeniedMessage =>
      'Flow pemeriksaan pasien hanya tersedia untuk dokter, perawat, dan bidan.';

  @override
  String get simulatedBiometricTitle => 'Identifikasi Sidik Jari';

  @override
  String get simulatedBiometricNote =>
      'Gunakan sensor sidik jari perangkat. Jika tidak tersedia, fallback SIMULASI tetap memilih pasien demo yang telah dipetakan. Gambar/template biometrik tidak disimpan.';

  @override
  String get biometricDialogTitle => 'Verifikasi Sidik Jari';

  @override
  String get biometricRunButton => 'Jalankan Simulasi (SIMULASI)';

  @override
  String get biometricSelectedTitle => 'Pasien demo terpilih:';

  @override
  String get biometricNoMapped =>
      'Tidak ada pasien demo yang dipetakan untuk token ini.';

  @override
  String get openExamination => 'Buka Pemeriksaan';

  @override
  String get patientSearchIntro =>
      'Cari pasien berdasarkan nama parsial, tahun lahir, atau tanggal lahir. Data hanya berasal dari database lokal perangkat.';

  @override
  String get patientSearchNameLabel => 'Nama pasien';

  @override
  String get patientSearchNameHint => 'Ketik sebagian nama';

  @override
  String get patientSearchBirthYearLabel => 'Tahun lahir';

  @override
  String get patientSearchBirthYearHint => 'cth: 1998';

  @override
  String get patientSearchBirthDateLabel => 'Tanggal lahir';

  @override
  String get pickBirthDate => 'Pilih tanggal lahir';

  @override
  String get patientSearchSubmit => 'Cari Pasien';

  @override
  String get patientSearchReset => 'Reset';

  @override
  String get patientSearchRegister => 'Daftarkan Pasien Baru';

  @override
  String get patientSearchError =>
      'Pencarian pasien gagal diakses dari database lokal.';

  @override
  String get patientSearchEmpty =>
      'Tidak ada pasien yang cocok dengan pencarian atau filter.';

  @override
  String patientSearchCount(int count) {
    return '$count pasien ditemukan';
  }

  @override
  String get patientSearchAmbiguous =>
      'Beberapa pasien cocok. Pilih salah satu hasil secara eksplisit agar pasien yang diperiksa tidak ambigu.';

  @override
  String patientResultBirth(String date) {
    return 'Lahir: $date';
  }

  @override
  String patientResultGender(String gender) {
    return 'Jenis kelamin: $gender';
  }

  @override
  String patientResultId(String id) {
    return 'ID: $id';
  }

  @override
  String newPatientRegistered(String name) {
    return 'Pasien baru berhasil didaftarkan: $name';
  }

  @override
  String get registrationTitle => 'Daftarkan Pasien Baru';

  @override
  String get registrationDeniedMessage =>
      'Pendaftaran pasien baru hanya tersedia untuk dokter, perawat, dan bidan.';

  @override
  String get registrationIntro =>
      'Daftarkan pasien baru. Nama lengkap dan tanggal lahir wajib diisi. Nomor telepon opsional sehingga pasien tanpa telepon tetap dapat didaftarkan.';

  @override
  String get registrationNameLabel => 'Nama lengkap *';

  @override
  String get registrationNameHint => 'Nama pasien';

  @override
  String get registrationGenderLabel => 'Jenis kelamin (opsional)';

  @override
  String get registrationBloodTypeLabel => 'Golongan darah (opsional)';

  @override
  String get registrationPhoneLabel => 'Nomor telepon (opsional)';

  @override
  String get registrationPhoneHint => 'Boleh dikosongkan';

  @override
  String get registrationAllergiesLabel => 'Alergi (opsional)';

  @override
  String get registrationMunicipalityLabel => 'Município (opsional)';

  @override
  String get registrationPostuLabel => 'Postu (opsional)';

  @override
  String get registrationSucoLabel => 'Suco (opsional)';

  @override
  String get registrationAldeiaLabel => 'Aldeia (opsional)';

  @override
  String get registrationSave => 'Simpan Pasien';

  @override
  String get registrationSaving => 'Menyimpan…';

  @override
  String get registrationSavedTitle => 'Pasien berhasil didaftarkan';

  @override
  String get registrationDuplicateTitle => 'Kemungkinan duplikasi pasien';

  @override
  String get registrationDuplicateMessage =>
      'Pasien dengan nama dan tanggal lahir yang sama sudah tercatat. Periksa kembali untuk menghindari duplikasi. Data tidak digabung otomatis.';

  @override
  String get registrationDuplicateContinue => 'Tetap Simpan';

  @override
  String get registrationDone => 'Selesai';

  @override
  String get registrationSubmitError =>
      'Pasien gagal disimpan ke database lokal. Periksa data lalu coba lagi.';

  @override
  String registrationRoleLine(String role) {
    return 'Role: $role';
  }

  @override
  String registrationPhoneLine(String phone) {
    return 'Telepon: $phone';
  }

  @override
  String get registrationSavedLocal =>
      'Data tersimpan di database lokal perangkat.';

  @override
  String get examinationPatientCardTitle => 'Pasien yang diperiksa';

  @override
  String get examinationSessionTitle => 'Sesi pemeriksaan';

  @override
  String examinationActiveAccount(String name, String id) {
    return 'Akun aktif: $name ($id)';
  }

  @override
  String get examinationSessionNote =>
      'Pasien yang diperiksa dipilih terpisah dan tidak mengubah akun aktif. Tab pribadi tetap menampilkan data akun aktif.';

  @override
  String get preExamSectionTitle => 'Ringkasan pra-pemeriksaan';

  @override
  String get preExamAllergyWarningTitle => 'Peringatan alergi';

  @override
  String get preExamAllergyUnknownTitle => 'Alergi belum diketahui';

  @override
  String get preExamAllergyUnknownMessage =>
      'Data alergi pasien belum diisi. Status ini berbeda dari \"tidak ada alergi\".';

  @override
  String get preExamAllergyNoneTitle => 'Tidak ada alergi yang diketahui';

  @override
  String get preExamPriorExaminersTitle => 'Pemeriksa terdahulu';

  @override
  String get preExamPriorExaminersEmpty =>
      'Belum ada pemeriksa terdahulu untuk pasien ini.';

  @override
  String get preExamHistoryTitle => 'Riwayat pemeriksaan sebelumnya';

  @override
  String get preExamHistoryEmpty =>
      'Belum ada riwayat pemeriksaan sebelumnya untuk pasien ini.';

  @override
  String get preExamSummaryLoadError =>
      'Ringkasan riwayat gagal dimuat dari database lokal.';

  @override
  String preExamLastExaminer(String date) {
    return 'Terakhir: $date';
  }

  @override
  String preExamHistoryComplaint(String value) {
    return 'Keluhan: $value';
  }

  @override
  String preExamHistoryExaminer(String name, String role) {
    return 'Pemeriksa: $name ($role)';
  }

  @override
  String preExamAllergySemantics(String text) {
    return 'Peringatan alergi: $text';
  }

  @override
  String get soapSectionTitle => 'Form SOAP';

  @override
  String get soapStageTitle =>
      'Tahap 2: Subjective, Objective, Assessment & Plan';

  @override
  String get soapStageNote =>
      'Isi keluhan utama dan tanda vital. Diagnosis, resep, dan tanggal kontrol hanya dapat diisi oleh dokter. Periksa kembali sebelum menyimpan pemeriksaan.';

  @override
  String get soapSectionSubjective => 'S — Subjective';

  @override
  String get soapSectionObjective => 'O — Objective';

  @override
  String get soapSectionAssessment => 'A — Assessment';

  @override
  String get soapSectionPlan => 'P — Plan';

  @override
  String get soapAssessmentQuickTitle => 'Diagnosis cepat';

  @override
  String get soapAssessmentQuickHint =>
      'Pilih salah satu bila sesuai (opsional).';

  @override
  String get soapFreeDiagnosisLabel => 'Diagnosis bebas (opsional)';

  @override
  String get soapFreeDiagnosisHint => 'cth: Gastroenteritis akut';

  @override
  String get soapPlanNoteLabel => 'Catatan rencana (opsional)';

  @override
  String get soapPlanNoteHint => 'cth: Istirahat, kontrol 3 hari';

  @override
  String get soapPrescriptionsTitle => 'Resep';

  @override
  String get soapPrescriptionsEmptyNote =>
      'Belum ada resep. Isi satu item resep atau biarkan kosong.';

  @override
  String get soapPrescriptionItemTitle => 'Resep';

  @override
  String get soapMedicineNameLabel => 'Nama obat *';

  @override
  String get soapDosageLabel => 'Dosis/aturan pakai *';

  @override
  String get soapFrequencyLabel => 'Frekuensi per hari *';

  @override
  String get soapDurationLabel => 'Durasi (hari) *';

  @override
  String get soapReminderTimesLabel =>
      'Waktu pengingat (HH:mm, pisahkan koma, opsional)';

  @override
  String get soapReminderTimesHint => 'cth: 08:00, 20:00';

  @override
  String get soapAddPrescription => 'Tambah resep';

  @override
  String get soapRemovePrescription => 'Hapus resep';

  @override
  String get soapNextCheckupLabel => 'Tanggal kontrol (opsional)';

  @override
  String get soapNextCheckupHint => 'YYYY-MM-DD';

  @override
  String get soapPickNextCheckup => 'Pilih tanggal kontrol';

  @override
  String get soapAppointmentSection => 'Tanggal kontrol';

  @override
  String get soapRoleRestrictedTitle => 'Akses A/P terbatas';

  @override
  String get soapRoleRestrictedMessage =>
      'Bagian Assessment (A), Plan (P), resep, dan tanggal kontrol hanya dapat diisi oleh dokter. Perawat dan bidan mengisi S/O saja.';

  @override
  String get soapSummaryDiagnosis => 'Diagnosis';

  @override
  String get soapSummaryPlanNote => 'Catatan rencana';

  @override
  String get soapSummaryPrescriptions => 'Resep';

  @override
  String get soapSummaryPrescriptionEmpty => 'Tidak diisi';

  @override
  String get soapSummaryNextCheckup => 'Tanggal kontrol';

  @override
  String get soapComplaintLabel => 'Keluhan utama *';

  @override
  String get soapComplaintHint => 'cth: Keluhan utama pasien';

  @override
  String get soapComplaintDetailLabel => 'Deskripsi tambahan (opsional)';

  @override
  String get soapSystolicLabel => 'Tekanan darah sistolik (mmHg)';

  @override
  String get soapDiastolicLabel => 'Tekanan darah diastolik (mmHg)';

  @override
  String get soapTemperatureLabel => 'Suhu tubuh (°C)';

  @override
  String get soapWeightLabel => 'Berat badan (kg)';

  @override
  String get soapPulseLabel => 'Denyut nadi (bpm)';

  @override
  String get soapOptionalHint => 'Opsional — boleh dikosongkan';

  @override
  String get soapVitalsNote =>
      'Semua tanda vital opsional. Isi hanya yang diukur.';

  @override
  String get soapSubmitButton => 'Validasi Form SOAP';

  @override
  String get soapValidatedTitle => 'Input SOAP valid';

  @override
  String get soapValidatedStageNote =>
      'Nilai sudah tervalidasi dan siap disimpan ke rekam medis.';

  @override
  String get soapSaveButton => 'Simpan Pemeriksaan';

  @override
  String get soapSavingButton => 'Menyimpan...';

  @override
  String get soapSaveSuccess => 'Pemeriksaan berhasil disimpan ke rekam medis.';

  @override
  String get soapSaveImmutableNote =>
      'Catatan pemeriksaan dan metadata pemeriksa tidak dapat diedit atau dihapus.';

  @override
  String get soapSaveError =>
      'Pemeriksaan gagal disimpan. Tidak ada data yang tersimpan; silakan coba lagi.';

  @override
  String get soapExtremeDialogTitle => 'Konfirmasi nilai ekstrem';

  @override
  String get soapExtremeDialogMessage =>
      'Beberapa nilai berada di luar rentang input yang wajar. Periksa kembali sebelum melanjutkan. Nilai tidak akan dikoreksi otomatis.';

  @override
  String get soapExtremeCancel => 'Periksa Kembali';

  @override
  String get soapExtremeConfirm => 'Tetap Lanjutkan';

  @override
  String get soapFieldSystolic => 'Tekanan darah sistolik';

  @override
  String get soapFieldDiastolic => 'Tekanan darah diastolik';

  @override
  String get soapFieldTemperature => 'Suhu tubuh';

  @override
  String get soapFieldWeight => 'Berat badan';

  @override
  String get soapFieldPulse => 'Denyut nadi';

  @override
  String soapExtremeWarning(
    String field,
    String value,
    String unit,
    String min,
    String max,
  ) {
    return '$field ($value $unit) di luar rentang wajar $min–$max $unit.';
  }

  @override
  String get soapSummaryComplaint => 'Keluhan utama';

  @override
  String get soapSummaryDetail => 'Deskripsi tambahan';

  @override
  String get soapSummaryBloodPressure => 'Tekanan darah';

  @override
  String get soapSummaryTemperature => 'Suhu tubuh';

  @override
  String get soapSummaryWeight => 'Berat badan';

  @override
  String get soapSummaryPulse => 'Denyut nadi';

  @override
  String soapPrescriptionSummary(
    String medicine,
    String dosage,
    int frequency,
    int duration,
  ) {
    return '$medicine ($dosage, ${frequency}x/hari, $duration hari)';
  }

  @override
  String get validationNameRequired => 'Nama lengkap wajib diisi';

  @override
  String get validationBirthGroup => 'Tanggal lahir wajib diisi';

  @override
  String get validationBirthInvalid => 'Tanggal lahir tidak valid';

  @override
  String get validationBirthFuture => 'Tanggal lahir tidak boleh di masa depan';

  @override
  String get validationDateFormat => 'Format tanggal harus YYYY-MM-DD';

  @override
  String get validationYearFormat => 'Tahun lahir harus 4 digit (1900–2200)';

  @override
  String get validationYearRange => 'Tahun lahir harus di antara 1900 dan 2200';

  @override
  String get validationDateControlInvalid => 'Tanggal kontrol tidak valid';

  @override
  String get validationDateControlPast =>
      'Tanggal kontrol tidak boleh lebih awal dari tanggal pemeriksaan';

  @override
  String get validationDateFormatCheckup =>
      'Format tanggal harus YYYY-MM-DD (cth: 2026-12-31)';

  @override
  String get validationQuickDiagnosisUnknown =>
      'Pilihan diagnosis cepat tidak dikenal';

  @override
  String get validationMedicineRequired => 'Nama obat wajib diisi';

  @override
  String get validationDosageRequired => 'Dosis/aturan pakai wajib diisi';

  @override
  String get validationFrequencyRequired => 'Frekuensi per hari wajib diisi';

  @override
  String get validationDurationRequired => 'Durasi hari wajib diisi';

  @override
  String get validationReminderFormat =>
      'Waktu pengingat harus berformat HH:mm (cth: 08:00, 20:00)';

  @override
  String get validationNumberInvalid => 'Masukkan angka yang valid';

  @override
  String get validationNumberNegative => 'Nilai tidak boleh negatif';

  @override
  String get validationNumberPositive => 'Nilai harus lebih dari 0';

  @override
  String get validationNumberWhole => 'Harus berupa bilangan bulat';

  @override
  String get validationComplaintRequired => 'Keluhan utama wajib diisi';

  @override
  String get unitBloodPressure => 'mmHg';

  @override
  String get unitTemperature => '°C';

  @override
  String get unitWeight => 'kg';

  @override
  String get unitPulse => 'bpm';

  @override
  String get unsavedChangesTitle => 'Perubahan belum disimpan';

  @override
  String get unsavedChangesMessage =>
      'Ada perubahan yang belum disimpan. Yakin keluar tanpa menyimpan?';

  @override
  String get unsavedChangesStay => 'Tetap di sini';

  @override
  String get unsavedChangesDiscard => 'Keluar tanpa menyimpan';

  @override
  String patientResultOpenSemantics(String name) {
    return 'Buka pemeriksaan untuk $name';
  }

  @override
  String notificationCompleteSemantics(String title) {
    return 'Tandai $title sudah diminum';
  }

  @override
  String get loadingPatientSearch => 'Mencari pasien...';

  @override
  String get loadingPreExamSummary => 'Memuat ringkasan pra-pemeriksaan...';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsSubtitle =>
      'Atur preferensi aplikasi lokal. Perubahan bahasa langsung berlaku.';

  @override
  String get biometricPromptReason =>
      'Autentikasi untuk mengidentifikasi pasien demo';

  @override
  String get biometricRealNote =>
      'Gunakan sensor sidik jari perangkat. Gambar/template biometrik tidak disimpan; hanya token dummy yang dipetakan ke pasien demo. Fallback simulasi tersedia berlabel SIMULASI.';

  @override
  String get biometricVerifyButton => 'Verifikasi Sidik Jari';

  @override
  String get biometricVerifying => 'Memverifikasi sidik jari...';

  @override
  String get biometricAuthFailed =>
      'Verifikasi sidik jari gagal. Coba lagi atau gunakan simulasi.';

  @override
  String get biometricAuthCancelled => 'Verifikasi sidik jari dibatalkan.';

  @override
  String get biometricAuthUnavailable =>
      'Perangkat ini tidak mendukung biometrik atau plugin tidak tersedia.';

  @override
  String get biometricAuthNotEnrolled =>
      'Belum ada sidik jari terdaftar di perangkat.';

  @override
  String get biometricAuthLockedOut =>
      'Biometrik terkunci sementara karena terlalu banyak percobaan. Coba lagi nanti.';

  @override
  String get biometricAuthError =>
      'Terjadi kesalahan verifikasi biometrik. Coba lagi atau gunakan simulasi.';

  @override
  String get biometricFallbackHint =>
      'Jika perangkat/emulator tidak mendukung sidik jari, gunakan simulasi berlabel SIMULASI.';
}
