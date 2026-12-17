import 'package:flutter/widgets.dart';

import '../../data/providers/locale_controller.dart';

/// Scope InheritedNotifier agar pemilih bahasa dapat mengubah locale aplikasi.
class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier;
  }

  static LocaleController of(BuildContext context) {
    final controller = maybeOf(context);
    if (controller == null) {
      throw StateError('LocaleScope tidak ditemukan di widget tree.');
    }
    return controller;
  }
}
