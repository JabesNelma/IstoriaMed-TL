# Audit Baseline v0.0.1 — IstoriaMed-TL

## Ringkasan Audit

- Repository berada pada branch `feat/v0.0.1-baseline`.
- Kode lama (backend NestJS dan frontend Isar/network) sudah dihapus dari
  working tree dan tidak dikembalikan.
- Proyek Flutter baru dibuat di root repository dengan nama aplikasi
  `istoriamed_tl` dan organization `com.istoriamed`, platform Android saja.
- Fase 1 tetap offline-first lokal: belum ada backend, API, remote database,
  atau dependensi jaringan untuk alur inti.

## Environment

- Flutter 3.44.4 (stable), Dart 3.12.2, DevTools 2.57.0
- Android SDK 36.0.0, build-tools 36.0.0
- Java OpenJDK 17.0.12 (Temurin)
- `flutter doctor`: Android toolchain memiliki peringatan lisensi Android
  belum diterima (`flutter doctor --android-licenses`).
- Tidak ada emulator atau perangkat Android yang terhubung saat audit
  (`flutter devices` hanya menampilkan Linux desktop dan Chrome;
  `flutter emulators` kosong).

## Struktur Baseline

```text
lib/
  main.dart
  app/app.dart
  core/constants/app_constants.dart
  data/.gitkeep
  features/.gitkeep
  l10n/.gitkeep
test/
  widget/app_test.dart
  unit/.gitkeep
  integration/.gitkeep
android/
pubspec.yaml
analysis_options.yaml
```

## Hasil QA

- `flutter pub get` — berhasil.
- `dart format .` — berhasil, 0 file berubah.
- `flutter analyze` — `No issues found!`.
- `flutter test` — `All tests passed!` (1 widget test baseline).
- `flutter build apk --debug` — percobaan pertama berjalan lama dan
  dipindahkan ke background tanpa output akhir; percobaan ulang selesai
  dalam 539.4 detik dan menghasilkan
  `build/app/outputs/flutter-apk/app-debug.apk`. Setelah itu build tidak
  diulang lagi sesuai instruksi.

## Keterbatasan Android

- Lisensi Android SDK belum diterima seluruhnya.
- Tidak tersedia emulator/perangkat Android untuk menjalankan aplikasi.
- Karena keterbatasan timeline unduhan Gradle, verifikasi pembukaan aplikasi
  di emulator belum dilakukan dan akan ditindaklanjuti pada tahap pengujian
  perangkat.

## Catatan

- `docs/PRD.md`, `docs/ROADMAP.md`, dan `docs/SCHEMA.md` tidak diubah.
- Checklist `ROADMAP.md` tidak dicentang.
