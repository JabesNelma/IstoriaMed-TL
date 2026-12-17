import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../core/widgets/demo_badge.dart';
import '../../../data/models/enums.dart';
import '../profile_labels.dart';

/// Dialog Switch Role demo. Hanya ditampilkan pada build debug/demo.
///
/// Memilih role akan mengganti akun aktif ke akun dummy role tersebut, bukan
/// mengubah role akun yang sedang aktif.
class RoleSwitcherDialog extends StatelessWidget {
  const RoleSwitcherDialog({super.key, required this.currentRole});

  final UserRole? currentRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.swap_horiz),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.roleSwitcherDialogTitle)),
          const DemoBadge(),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                l10n.roleSwitcherDialogNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final role in UserRole.values)
              ListTile(
                key: ValueKey<String>('role-option-${role.dbValue}'),
                leading: Icon(
                  role == currentRole
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(ProfileLabels.role(l10n, role)),
                subtitle: Text(ProfileLabels.roleSummary(l10n, role)),
                onTap: () => Navigator.of(context).pop(role),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
