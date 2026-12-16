import 'package:flutter/widgets.dart';

import '../../data/providers/active_account_controller.dart';

/// Scope InheritedNotifier agar widget dapat membaca akun aktif tanpa SQL.
class ActiveAccountScope extends InheritedNotifier<ActiveAccountController> {
  const ActiveAccountScope({
    super.key,
    required ActiveAccountController controller,
    required super.child,
  }) : super(notifier: controller);

  static ActiveAccountController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ActiveAccountScope>();
    if (scope == null) {
      throw StateError('ActiveAccountScope tidak ditemukan di widget tree.');
    }
    return scope.notifier!;
  }

  static ActiveAccountController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ActiveAccountScope>()
        ?.notifier;
  }
}
