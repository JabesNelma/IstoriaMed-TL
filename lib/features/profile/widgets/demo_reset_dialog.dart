import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

/// Dialog konfirmasi reset database demo. Hanya dipanggil dari build
/// debug/demo. Mengembalikan `true` bila pengguna mengonfirmasi reset.
Future<bool?> showDemoResetDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final colorScheme = theme.colorScheme;
      final l10n = dialogContext.l10n;
      return AlertDialog(
        key: const ValueKey<String>('demo-reset-dialog'),
        icon: Icon(Icons.restart_alt, color: colorScheme.error),
        title: Text(l10n.demoResetConfirmTitle),
        content: Text(l10n.demoResetConfirmMessage),
        actions: [
          TextButton(
            key: const ValueKey<String>('demo-reset-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey<String>('demo-reset-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.demoResetConfirmAction),
          ),
        ],
      );
    },
  );
}
