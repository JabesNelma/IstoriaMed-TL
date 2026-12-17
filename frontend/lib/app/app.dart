import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/providers/auth_scope.dart';
import 'package:istoriamed_tl/app/providers/sync_scope.dart';
import 'package:istoriamed_tl/app/providers/locale_scope.dart';
import 'package:istoriamed_tl/app/shell/role_home_shell.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/data/auth/auth_controller.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/sync/sync_controller.dart';
import 'package:istoriamed_tl/features/auth/auth_gate.dart';
import 'package:istoriamed_tl/features/role_selection/role_selection_page.dart';

class IstoriaMedApp extends StatefulWidget {
  const IstoriaMedApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.activeAccountController,
    this.localeController,
    this.authController,
    this.syncController,
    this.showRoleSelectionOnStart = false,
    this.clock,
  });

  final ThemeMode themeMode;

  /// Sumber waktu opsional untuk test deterministik (diteruskan ke shell).
  final DateTime Function()? clock;

  /// Controller akun aktif. Bila `null`, aplikasi tetap dapat dirender untuk
  /// test shell; fitur yang membutuhkan akun aktif menampilkan state kosong.
  final ActiveAccountController? activeAccountController;

  /// Controller locale. Bila `null`, aplikasi memakai locale default `tet`
  /// dalam memori (tanpa persistensi).
  final LocaleController? localeController;

  /// Controller autentikasi backend. Bila tersedia, halaman awal aplikasi
  /// adalah AuthGate (Welcome/Login/Register) sungguhan.
  final AuthController? authController;

  /// Controller sinkronisasi offline-first (opsional untuk test mode).
  final SyncController? syncController;

  /// Menampilkan layar pemilihan role demo sebelum masuk ke shell aplikasi.
  /// Hanya berlaku saat [activeAccountController] tersedia.
  final bool showRoleSelectionOnStart;

  @override
  State<IstoriaMedApp> createState() => _IstoriaMedAppState();
}

class _IstoriaMedAppState extends State<IstoriaMedApp>
    with WidgetsBindingObserver {
  late LocaleController _localeController;
  LocaleController? _ownedLocaleController;
  late bool _showRoleSelection;

  @override
  void initState() {
    super.initState();
    final provided = widget.localeController;
    if (provided != null) {
      _localeController = provided;
    } else {
      _ownedLocaleController = LocaleController();
      _localeController = _ownedLocaleController!;
    }
    _showRoleSelection =
        widget.showRoleSelectionOnStart &&
        widget.activeAccountController != null;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final auth = widget.authController;
      final sync = widget.syncController;
      if (auth != null && auth.isAuthenticated) {
        auth.validateSession().then((_) {
          if (auth.isAuthenticated) {
            sync?.syncNow();
          }
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant IstoriaMedApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.localeController != oldWidget.localeController &&
        widget.localeController != null) {
      _ownedLocaleController?.dispose();
      _ownedLocaleController = null;
      _localeController = widget.localeController!;
    }
    if (widget.activeAccountController != oldWidget.activeAccountController ||
        widget.showRoleSelectionOnStart != oldWidget.showRoleSelectionOnStart) {
      _showRoleSelection =
          widget.showRoleSelectionOnStart &&
          widget.activeAccountController != null;
    }
  }

  void _enterShellAfterRoleSelection() {
    if (!mounted) {
      return;
    }
    setState(() => _showRoleSelection = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ownedLocaleController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LocaleScope(
      controller: _localeController,
      child: ListenableBuilder(
        listenable: _localeController,
        builder: (context, _) {
          final app = MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: widget.themeMode,
            locale: _localeController.locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            localeResolutionCallback: (locale, supported) {
              return LocaleController.resolveLocale(locale?.languageCode);
            },
            home: _showRoleSelection
                ? RoleSelectionPage(onContinue: _enterShellAfterRoleSelection)
                : widget.authController != null
                ? AuthGate(
                    authController: widget.authController!,
                    syncController: widget.syncController,
                    clock: widget.clock,
                  )
                : RoleHomeShell(clock: widget.clock),
          );
          Widget result = app;
          final sync = widget.syncController;
          if (sync != null) {
            result = SyncScope(controller: sync, child: result);
          }
          final auth = widget.authController;
          if (auth != null) {
            result = AuthScope(controller: auth, child: result);
          }
          final controller = widget.activeAccountController;
          if (controller != null) {
            result = ActiveAccountScope(controller: controller, child: result);
          }
          return result;
        },
      ),
    );
  }
}
