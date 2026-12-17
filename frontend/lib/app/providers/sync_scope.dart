import 'package:flutter/widgets.dart';

import '../../data/sync/sync_controller.dart';

class SyncScope extends InheritedNotifier<SyncController> {
  const SyncScope({
    super.key,
    required SyncController controller,
    required super.child,
  }) : super(notifier: controller);

  static SyncController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SyncScope>();
    if (scope == null) {
      throw StateError('SyncScope tidak ditemukan di widget tree.');
    }
    return scope.notifier!;
  }

  static SyncController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SyncScope>()?.notifier;
  }
}
