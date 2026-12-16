# Changelog

Semua perubahan penting pada IstoriaMed-TL dicatat di file ini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/) dan
versi mengikuti Semantic Versioning.

## [0.0.1] - 2026-12-17

### Added
- Baseline proyek Flutter Android offline-first `istoriamed_tl`
  (organization `com.istoriamed`) dengan struktur `lib/`, `test/`, dan
  `android/`.
- Halaman baseline Material yang menampilkan nama aplikasi dan indikator
  `DEMO`.
- Widget test baseline untuk memastikan judul aplikasi dan indikator
  `DEMO` tampil.
- Dokumentasi `docs/BASELINE_AUDIT.md` dan
  `docs/releases/v0.0.1.md`.
- Konfigurasi `.gitignore` untuk artefak build, `.dart_tool/`, `.idea/`,
  dan file environment `.env`.

### Changed
- Mengganti kode lama (backend NestJS dan frontend Isar/network) dengan
  proyek Flutter fase 1 tanpa backend/API/database remote.
- `docs/ROADMAP.md`: menandai milestone v0.0.1 dan aturan eksekusi yang
  telah terpenuhi sebagai selesai.

### Known issues
- Aplikasi belum diverifikasi berjalan di emulator/perangkat Android
  karena environment tidak menyediakan emulator/perangkat dan lisensi
  Android SDK belum diterima. APK debug berhasil dibangun di
  `build/app/outputs/flutter-apk/app-debug.apk`.
