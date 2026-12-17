import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';

/// Dialog konfirmasi sebelum meninggalkan form dengan perubahan belum
/// disimpan.
///
/// Mengembalikan `true` bila pengguna memilih keluar tanpa menyimpan, `false`
/// atau `null` bila tetap berada di form.
Future<bool?> showUnsavedChangesDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final colorScheme = theme.colorScheme;
      final l10n = dialogContext.l10n;
      return AlertDialog(
        key: const ValueKey<String>('unsaved-changes-dialog'),
        icon: Icon(Icons.warning_amber_rounded, color: colorScheme.error),
        title: Text(l10n.unsavedChangesTitle),
        content: Text(l10n.unsavedChangesMessage),
        actions: [
          TextButton(
            key: const ValueKey<String>('unsaved-changes-stay'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.unsavedChangesStay),
          ),
          FilledButton(
            key: const ValueKey<String>('unsaved-changes-discard'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.unsavedChangesDiscard),
          ),
        ],
      );
    },
  );
}
