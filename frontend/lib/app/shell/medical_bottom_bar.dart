import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';

import 'app_tab.dart';

/// Bottom navigation untuk tenaga medis dengan lima slot: Home, Istoria, `+`
/// tengah, Notifikasi, Profil.
///
/// Tombol `+` bukan tab permanen; ia membuka flow Pemeriksaan Pasien.
class MedicalBottomBar extends StatelessWidget {
  const MedicalBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onExaminationTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onExaminationTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    Widget tabSlot(AppTab tab) {
      final label = tab.label(l10n);
      final selected = selectedIndex == tab.index;
      final color = selected
          ? colorScheme.primary
          : colorScheme.onSurfaceVariant;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          onTap: () => onTabSelected(tab.index),
          excludeSemantics: true,
          child: InkWell(
            key: ValueKey<String>('medical-nav-${tab.name}'),
            onTap: () => onTabSelected(tab.index),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? tab.selectedIcon : tab.icon,
                    size: 22,
                    color: color,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: colorScheme.surface,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              tabSlot(AppTab.home),
              tabSlot(AppTab.istoria),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: l10n.examinationTitle,
                    onTap: onExaminationTap,
                    excludeSemantics: true,
                    child: Tooltip(
                      message: l10n.examinationTitle,
                      excludeFromSemantics: true,
                      child: Material(
                        color: colorScheme.primary,
                        elevation: 4,
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: const ValueKey<String>('medical-exam-button'),
                          customBorder: const CircleBorder(),
                          onTap: onExaminationTap,
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Icon(
                              Icons.add,
                              size: 28,
                              color: colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              tabSlot(AppTab.notifications),
              tabSlot(AppTab.profile),
            ],
          ),
        ),
      ),
    );
  }
}
