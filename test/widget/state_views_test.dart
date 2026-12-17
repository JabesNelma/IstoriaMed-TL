import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';

void main() {
  testWidgets('LoadingStateView menampilkan indikator dan pesan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(body: LoadingStateView(message: 'Memuat data pasien')),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat data pasien'), findsOneWidget);
  });

  testWidgets('ErrorStateView menampilkan pesan dan memanggil retry', (
    tester,
  ) async {
    var retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: ErrorStateView(
            message: 'Database lokal tidak dapat dibuka.',
            onRetry: () => retryCount++,
            retryLabel: 'Ulangi',
          ),
        ),
      ),
    );

    expect(find.text('Terjadi kesalahan'), findsOneWidget);
    expect(find.text('Database lokal tidak dapat dibuka.'), findsOneWidget);
    expect(find.text('Ulangi'), findsOneWidget);

    await tester.tap(find.text('Ulangi'));
    expect(retryCount, 1);
  });

  testWidgets('ErrorStateView tanpa callback tidak menampilkan tombol', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(body: ErrorStateView(message: 'Gagal memuat.')),
      ),
    );

    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('EmptyStateView menampilkan judul, pesan, dan aksi', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: EmptyStateView(
            title: 'Belum ada riwayat',
            message: 'Pemeriksaan yang tersimpan akan tampil di sini.',
            action: FilledButton(onPressed: () {}, child: const Text('Tambah')),
          ),
        ),
      ),
    );

    expect(find.text('Belum ada riwayat'), findsOneWidget);
    expect(
      find.text('Pemeriksaan yang tersimpan akan tampil di sini.'),
      findsOneWidget,
    );
    expect(find.text('Tambah'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
  });
}
