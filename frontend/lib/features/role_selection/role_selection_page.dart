import 'package:flutter/material.dart';

import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/core/widgets/demo_badge.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/features/profile/profile_labels.dart';

/// Layar pemilihan role/akun demo yang tampil sebelum shell aplikasi.
///
/// Layar ini hanya mengganti akun aktif ke akun dummy yang sudah tersedia
/// untuk role terpilih; role pada baris pengguna di database tidak diubah.
class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key, required this.onContinue});

  /// Dipanggil setelah akun dummy role terpilih berhasil diaktifkan.
  final VoidCallback onContinue;

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  UserRole? _selectedRole;
  bool _isSubmitting = false;
  bool _hasError = false;
  bool _missingAccount = false;

  UserRole _effectiveRole(ActiveAccountController? controller) {
    return _selectedRole ?? controller?.role ?? UserRole.patient;
  }

  void _selectRole(UserRole role) {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _selectedRole = role;
      _hasError = false;
      _missingAccount = false;
    });
  }

  Future<void> _continue() async {
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      setState(() => _hasError = true);
      return;
    }
    final role = _effectiveRole(controller);
    setState(() {
      _isSubmitting = true;
      _hasError = false;
      _missingAccount = false;
    });
    try {
      final available = await controller.hasAccountForRole(role);
      if (!mounted) {
        return;
      }
      if (!available) {
        setState(() {
          _isSubmitting = false;
          _missingAccount = true;
        });
        return;
      }
      await controller.switchToRole(role);
      if (!mounted) {
        return;
      }
      setState(() => _isSubmitting = false);
      widget.onContinue();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    final selectedRole = _effectiveRole(controller);

    return Scaffold(
      key: const ValueKey<String>('role-selection-page'),
      appBar: AppBar(
        title: Text(
          l10n.roleSelectionTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: DemoBadge()),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      container: true,
                      label: l10n.roleSelectionDemoLabel,
                      child: ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.science_outlined,
                                color: colorScheme.onTertiaryContainer,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.roleSelectionDemoLabel,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colorScheme.onTertiaryContainer,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.roleSelectionTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.roleSelectionSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.roleSelectionDemoNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final role in UserRole.values) ...[
                      _RoleOptionCard(
                        role: role,
                        selected: role == selectedRole,
                        enabled: !_isSubmitting,
                        onTap: () => _selectRole(role),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_missingAccount || _hasError) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _missingAccount
                            ? l10n.roleSelectionNoAccount
                            : l10n.roleSelectionError,
                        key: const ValueKey<String>('role-selection-error'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton(
                    key: const ValueKey<String>('role-selection-continue'),
                    onPressed: _isSubmitting ? null : _continue,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: _isSubmitting
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(l10n.roleSelectionContinuing),
                            ],
                          )
                        : Text(l10n.roleSelectionContinue),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.role,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final UserRole role;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  IconData get _icon {
    return switch (role) {
      UserRole.patient => Icons.person_outline,
      UserRole.doctor => Icons.medical_services_outlined,
      UserRole.nurse => Icons.health_and_safety_outlined,
      UserRole.midwife => Icons.pregnant_woman_outlined,
      UserRole.admin => Icons.admin_panel_settings_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final roleLabel = ProfileLabels.role(l10n, role);
    final summary = ProfileLabels.roleSummary(l10n, role);

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      label: l10n.roleSelectionOptionSemantics(roleLabel, summary),
      child: ExcludeSemantics(
        child: Material(
          key: ValueKey<String>('role-selection-option-${role.dbValue}'),
          color: selected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: selected
                          ? colorScheme.primary
                          : colorScheme.secondaryContainer,
                      foregroundColor: selected
                          ? colorScheme.onPrimary
                          : colorScheme.onSecondaryContainer,
                      child: Icon(_icon, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            roleLabel,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summary,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: selected
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
