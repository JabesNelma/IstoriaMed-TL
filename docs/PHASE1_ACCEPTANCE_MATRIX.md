# Matriks Acceptance Criteria Fase 1

Dokumen ini memetakan acceptance criteria fase 1 (`docs/ROADMAP.md` dan
`docs/PRD.md`) ke test yang membuktikannya. Seluruh test dijalankan dengan
`flutter test` pada SQLite lokal (`sqflite_common_ffi`) tanpa backend/network.

## Kriteria Penerimaan Global PRD

| # | Kriteria | Bukti test |
|---|----------|------------|
| 1 | `flutter pub get` berhasil | Validasi rilis v0.0.19 dan v0.1.0 |
| 2 | `flutter analyze` 0 error | Validasi rilis v0.0.19 dan v0.1.0 (`No issues found!`) |
| 3 | `flutter test` lulus | 239 test lulus pada v0.0.19; 243 test lulus pada v0.1.0 |
| 4 | Integration test alur pasien & tenaga medis | `test/integration/phase1_regression_test.dart`, `test/integration/offline_flow_test.dart`, `test/integration/examination_save_test.dart`, `test/integration/demo_reset_test.dart` |
| 5 | Berjalan di emulator/perangkat Android fisik | Build debug APK berhasil (`docs/releases/v0.1.0.md`); perangkat fisik tidak tersedia di environment |
| 6 | Dapat digunakan dalam airplane mode | `test/unit/offline_test.dart`, `test/integration/offline_flow_test.dart`; verifikasi fisik belum dijalankan (`docs/KNOWN_ISSUES.md`) |
| 7 | Database konsisten setelah force close/reopen | `test/integration/phase1_regression_test.dart`, `test/integration/phase1_regression_widget_test.dart`, `test/integration/database_schema_test.dart`, `test/integration/locale_controller_test.dart` |
| 8 | Tidak ada registrasi tenaga medis | `test/unit/phase1_acceptance_test.dart`, `test/unit/role_policy_test.dart`, `test/widget/patient_registration_page_test.dart` |
| 12 | Role switcher & reset demo hanya debug/demo | `test/unit/phase1_acceptance_test.dart`, `test/widget/profile_page_test.dart`, `test/widget/demo_reset_test.dart` |
| 9 | Tidak ada edit/hapus pemeriksaan | `test/unit/phase1_acceptance_test.dart`, `test/integration/examination_save_test.dart`, `test/widget/istoria_page_test.dart` |
| 10 | Tiga bahasa dapat diganti tanpa restart | `test/widget/localization_widget_test.dart`, `test/integration/locale_controller_test.dart`, `test/integration/phase1_regression_test.dart`, `test/widget/phase1_regression_widget_test.dart` |
| 11 | Semua seed ditandai DEMO dan fiktif | `test/integration/demo_seeder_test.dart`, `test/integration/phase1_regression_test.dart`, `test/unit/demo_qr_payload_test.dart` |

## Milestone Roadmap

| Versi | Fokus | Bukti test utama |
|-------|-------|------------------|
| v0.0.2 | Tema, shell, state | `test/widget/theme_test.dart`, `test/widget/app_shell_test.dart`, `test/widget/state_views_test.dart`, `test/widget/layout_resilience_test.dart` |
| v0.0.3 | SQLite schema v1 + migration runner | `test/integration/database_schema_test.dart`, `test/integration/migration_test.dart` |
| v0.0.4 | Seeder demo & akun aktif | `test/integration/demo_seeder_test.dart`, `test/integration/active_account_controller_test.dart` |
| v0.0.5 | Model, repository, role policy | `test/unit/models_test.dart`, `test/unit/role_policy_test.dart`, `test/integration/repositories_test.dart`, `test/unit/date_codec_test.dart` |
| v0.0.6 | Navigasi 4 tab pasien | `test/widget/patient_shell_test.dart`, `test/widget/app_test.dart` |
| v0.0.7 | Profil & role switcher demo | `test/widget/profile_page_test.dart`, `test/unit/demo_qr_payload_test.dart`, `test/unit/phase1_acceptance_test.dart` |
| v0.0.8 | Beranda pasien | `test/integration/home_repository_test.dart`, `test/widget/home_page_test.dart`, `test/unit/home_summary_test.dart` |
| v0.0.9 | Istoria pribadi | `test/integration/istoria_repository_test.dart`, `test/widget/istoria_page_test.dart` |
| v0.0.10 | Notifikasi & reminder lokal | `test/integration/reminder_scheduler_test.dart`, `test/widget/notifications_page_test.dart`, `test/integration/phase1_regression_test.dart` |
| v0.0.11 | Flow pemeriksaan & pencarian | `test/widget/medical_navigation_test.dart`, `test/widget/patient_search_page_test.dart` |
| v0.0.12 | Pendaftaran pasien tanpa telepon | `test/unit/patient_registration_validator_test.dart`, `test/integration/patient_registration_repository_test.dart`, `test/widget/patient_registration_page_test.dart` |
| v0.0.13 | Ringkasan pra-pemeriksaan & biometrik mock | `test/integration/mock_biometric_identifier_test.dart`, `test/widget/patient_examination_summary_test.dart`, `test/unit/pre_examination_labels_test.dart` |
| v0.0.14 | SOAP S/O + validasi | `test/unit/soap_validator_test.dart`, `test/widget/soap_form_test.dart` |
| v0.0.15 | SOAP A/P berbasis role | `test/unit/soap_assessment_plan_validator_test.dart`, `test/widget/soap_form_test.dart` |
| v0.0.16 | Simpan pemeriksaan atomik + audit | `test/integration/examination_save_test.dart`, `test/widget/examination_save_test.dart`, `test/integration/phase1_regression_test.dart` |
| v0.0.17 | Internasionalisasi 3 bahasa | `test/unit/localization_test.dart`, `test/integration/locale_controller_test.dart`, `test/widget/localization_widget_test.dart` |
| v0.0.18 | Hardening UX, a11y, offline, query | `test/widget/accessibility_test.dart`, `test/widget/unsaved_changes_test.dart`, `test/widget/full_flow_layout_test.dart`, `test/integration/query_plan_test.dart`, `test/unit/offline_test.dart`, `test/integration/offline_flow_test.dart` |
| v0.0.19 | Regression suite, migration, cold start/reopen | `test/integration/phase1_regression_test.dart`, `test/integration/migration_test.dart`, `test/widget/phase1_regression_widget_test.dart`, `test/unit/phase1_acceptance_test.dart` |
| v0.1.0 | Feature freeze, RC lokal, dokumentasi, demo reset | `test/integration/demo_reset_test.dart`, `test/widget/demo_reset_test.dart`, `test/unit/phase1_acceptance_test.dart`, `test/unit/offline_test.dart`, `docs/SECURITY_LIMITS.md`, `docs/KNOWN_ISSUES.md`, `docs/releases/v0.1.0.md` |
