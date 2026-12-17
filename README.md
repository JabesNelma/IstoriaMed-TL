# IstoriaMed-TL

IstoriaMed-TL adalah aplikasi Rekam Medis Elektronik (RME/EMR) untuk pasien dan
tenaga medis di Timor-Leste. Fase 1 berfokus pada aplikasi **Flutter Android
offline-first** dengan database lokal SQLite (`sqflite`) dan **tanpa backend,
API, cloud database, atau dependensi jaringan**.

> Prototipe lokal untuk validasi alur dan UX. Seluruh data demo bersifat fiktif
> dan bukan untuk penggunaan klinis nyata.

## Stack Fase 1

- Flutter stable + Dart (Material 3)
- SQLite lokal via `sqflite`
- State management ringan (`ChangeNotifier` + `InheritedNotifier`) dan navigasi `Navigator`/`IndexedStack`
- `flutter_localizations` + `intl` + ARB untuk Tetum (`tet`, default), Português (`pt`), Indonesia (`id`)
- Testing: `flutter_test`, unit test, widget test, integration test
- Lint: `flutter_lints`

## Struktur Proyek

```
lib/
  app/          # root app, router, theme, localization
  core/         # constants, errors, utils, widgets
  data/         # database, models, repositories
  features/     # home, istoria, notifications, profile, examination, dll.
  l10n/         # ARB dan hasil generate localization
test/
  unit/
  widget/
  integration/
docs/
  PRD.md
  ROADMAP.md
  SCHEMA.md
```

## Fitur Fase 1 (Feature Freeze v0.1.0)

- Empat tab pasien: Beranda (identitas darurat, jadwal obat/kontrol), Istoria
  (timeline + detail read-only), Notifikasi (pengingat obat/kontrol in-app),
  Profil (biodata, QR demo aman, simulasi sidik jari, pemilih bahasa).
- Tenaga medis demo (dokter/perawat/bidan): tombol `+` untuk pencarian pasien,
  pendaftaran pasien tanpa telepon, ringkasan pra-pemeriksaan + biometrik mock,
  form SOAP sesuai role (perawat/bidan hanya S/O), penyimpanan atomik dengan
  audit immutable di level aplikasi/repository.
- Admin Rumah Sakit (v0.2.0): shell admin non-klinis untuk mendaftarkan
  pasien, mengelola stok obat (indikator stok menipis), mengatur jadwal &
  kehadiran dokter dengan filter tanggal/jam, dan melihat konsultasi hari ini
  secara read-only. Seeder hanya membuat akun staf demo (admin/dokter/
  perawat/bidan); data pasien/medis mulai kosong dan diinput lewat admin.
- Tiga bahasa: Tetum (default), Português, Indonesia, dapat diganti tanpa
  restart dan tersimpan setelah restart.
- Offline-first, local-only: SQLite lokal, tanpa backend/API/izin jaringan.
- Switch Role dan Reset Data Demo hanya tersedia pada build debug/demo
  (`kDebugMode`) dengan label SIMULASI; reset memerlukan konfirmasi.

> **Batasan keamanan:** database lokal belum dienkripsi, role switcher bukan
> autentikasi produksi, sidik jari adalah mock, dan data seed fiktif. Jangan
> gunakan data pasien nyata. Baca
> [docs/SECURITY_LIMITS.md](docs/SECURITY_LIMITS.md) sebelum pilot.

## Menjalankan dan QA

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

Target platform: Android. Proyek tidak memerlukan backend atau koneksi
internet untuk alur inti aplikasi.

## Dokumentasi

- [docs/PRD.md](docs/PRD.md) — Product Requirements Document
- [docs/ROADMAP.md](docs/ROADMAP.md) — Roadmap versi fase 1
- [docs/SCHEMA.md](docs/SCHEMA.md) — Schema SQLite dan demo seeder
- [docs/PHASE1_ACCEPTANCE_MATRIX.md](docs/PHASE1_ACCEPTANCE_MATRIX.md) — Pemetaan acceptance criteria ke test
- [docs/SECURITY_LIMITS.md](docs/SECURITY_LIMITS.md) — Batasan keamanan dan privasi fase 1
- [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md) — Known issues dan risiko fase 1
- [docs/releases/v0.2.0.md](docs/releases/v0.2.0.md) — Laporan rilis v0.2.0 (role Admin Rumah Sakit)
- [docs/releases/v0.1.0.md](docs/releases/v0.1.0.md) — Laporan release candidate lokal v0.1.0
- [docs/BASELINE_AUDIT.md](docs/BASELINE_AUDIT.md) — Hasil audit baseline v0.0.1
- [CHANGELOG.md](CHANGELOG.md) — Catatan perubahan per versi
