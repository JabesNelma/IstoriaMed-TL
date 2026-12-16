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
- State management ringan dan satu sistem navigasi (ditentukan pada milestone berikutnya)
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
- [docs/BASELINE_AUDIT.md](docs/BASELINE_AUDIT.md) — Hasil audit baseline v0.0.1
