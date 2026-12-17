import 'package:flutter/material.dart';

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

    Widget tabSlot(AppTab tab) {
      final selected = selectedIndex == tab.index;
      final color = selected
          ? colorScheme.primary
          : colorScheme.onSurfaceVariant;
      return Expanded(
        child: InkWell(
          key: ValueKey<String>('medical-nav-${tab.name}'),
          onTap: () => onTabSelected(tab.index),
          child: Semantics(
            button: true,
            selected: selected,
            label: tab.label,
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
                    tab.label,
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
                  child: Tooltip(
                    message: 'Pemeriksaan Pasien',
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
                          child: Semantics(
                            button: true,
                            label: 'Pemeriksaan Pasien',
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
