import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/shell/role_home_shell.dart';
import '../../core/constants/app_constants.dart';
import '../../data/auth/auth_controller.dart';
import '../../data/sync/sync_controller.dart';
import 'auth_page.dart';

/// Gerbang autentikasi: splash -> welcome/login/register -> shell sesuai role.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authController,
    this.syncController,
    this.clock,
  });

  final AuthController authController;
  final SyncController? syncController;
  final DateTime Function()? clock;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _initialized = false;
  bool _syncRequestedForSession = false;

  @override
  void initState() {
    super.initState();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.authController.initialize();
        }
      });
    }
    widget.authController.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    widget.authController.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (!widget.authController.isAuthenticated) {
      _syncRequestedForSession = false;
      return;
    }
    if (!_syncRequestedForSession) {
      _syncRequestedForSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.syncController?.syncNow();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final l10n = context.l10n;
        switch (widget.authController.status) {
          case AuthStatus.initializing:
            return Scaffold(
              key: const ValueKey<String>('auth-splash'),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.health_and_safety_outlined, size: 56),
                    const SizedBox(height: 12),
                    Text(
                      AppConstants.appName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(l10n.authSplashMessage),
                  ],
                ),
              ),
            );
          case AuthStatus.unauthenticated:
            return AuthPage(authController: widget.authController);
          case AuthStatus.authenticated:
            if (!_syncRequestedForSession) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && widget.authController.isAuthenticated) {
                  _syncRequestedForSession = true;
                  widget.syncController?.syncNow();
                }
              });
            }
            return RoleHomeShell(clock: widget.clock);
        }
      },
    );
  }
}
