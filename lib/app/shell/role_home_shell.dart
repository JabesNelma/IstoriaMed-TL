import 'package:flutter/material.dart';

import '../../data/models/enums.dart';
import '../../features/admin/admin_shell.dart';
import '../providers/active_account_scope.dart';
import 'patient_shell.dart';

/// Memilih shell sesuai role akun aktif: Admin Rumah Sakit memakai
/// [AdminShell], pasien dan tenaga medis tetap memakai [PatientShell].
class RoleHomeShell extends StatelessWidget {
  const RoleHomeShell({super.key, this.clock});

  /// Sumber waktu opsional untuk test deterministik halaman admin.
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final role = ActiveAccountScope.maybeOf(context)?.role;
    if (role == UserRole.admin) {
      return AdminShell(clock: clock);
    }
    return const PatientShell();
  }
}
