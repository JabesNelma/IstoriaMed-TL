import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../app/providers/sync_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sync_status_icon.dart';
import '../../data/models/doctor_schedule.dart';
import '../../data/models/enums.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/doctor_schedule_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/sync/sync_controller.dart';
import '../profile/profile_labels.dart';

/// Halaman admin untuk mengelola jadwal & kehadiran dokter serta memfilter
/// berdasarkan tanggal dan jam.
class AdminSchedulesPage extends StatefulWidget {
  const AdminSchedulesPage({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  State<AdminSchedulesPage> createState() => _AdminSchedulesPageState();
}

class _AdminSchedulesPageState extends State<AdminSchedulesPage> {
  bool _started = false;
  bool _loading = false;
  SyncState? _lastSyncState;
  Object? _error;
  DateTime? _selectedDate;
  String _selectedTime = '08:00';
  List<DoctorSchedule> _schedules = const <DoctorSchedule>[];
  List<User> _doctors = const <User>[];

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ActiveAccountScope.maybeOf(context);
    final syncState = SyncScope.maybeOf(context)?.state;
    if (!_started) {
      _started = true;
      _lastSyncState = syncState;
      final now = _now;
      _selectedDate = DateTime(now.year, now.month, now.day);
      _selectedTime = DoctorSchedule.formatTimeOfDay(now.hour, now.minute);
      if (controller != null) {
        _load(controller);
      }
      return;
    }
    if (controller != null &&
        syncState == SyncState.success &&
        _lastSyncState != SyncState.success) {
      _load(controller);
    }
    _lastSyncState = syncState;
  }

  DoctorScheduleRepository _scheduleRepository(
    ActiveAccountController controller,
  ) {
    return DoctorScheduleRepository(controller.database);
  }

  Future<void> _load(ActiveAccountController controller) async {
    final date = _selectedDate;
    if (date == null) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final doctors = await UserRepository(
        controller.database,
      ).findByRole(UserRole.doctor);
      final schedules = await _scheduleRepository(
        controller,
      ).listByDateAndTime(date, _selectedTime);
      if (!mounted) {
        return;
      }
      setState(() {
        _doctors = doctors;
        _schedules = schedules;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _pickDate(ActiveAccountController controller) async {
    final date = _selectedDate ?? _now;
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: context.l10n.adminSchedulesPickDate,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(
      () => _selectedDate = DateTime(picked.year, picked.month, picked.day),
    );
    await _load(controller);
  }

  Future<void> _pickTime(ActiveAccountController controller) async {
    final parts = _selectedTime.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 8,
        minute: int.tryParse(parts[1]) ?? 0,
      ),
      helpText: context.l10n.adminSchedulesPickTime,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _selectedTime = DoctorSchedule.formatTimeOfDay(
        picked.hour,
        picked.minute,
      );
    });
    await _load(controller);
  }

  Future<void> _openForm(
    ActiveAccountController controller, {
    DoctorSchedule? existing,
  }) async {
    final date = _selectedDate ?? DateTime(_now.year, _now.month, _now.day);
    final result = await showDialog<_ScheduleFormResult>(
      context: context,
      builder: (_) => _ScheduleFormDialog(
        doctors: _doctors,
        initialDate: existing?.scheduleDate ?? date,
        existing: existing,
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    final l10n = context.l10n;
    try {
      final repository = _scheduleRepository(controller);
      if (existing == null) {
        await repository.createSchedule(
          doctorId: result.doctorId,
          scheduleDate: result.date,
          startTime: result.startTime,
          endTime: result.endTime,
          isPresent: result.isPresent,
        );
      } else {
        await repository.updateSchedule(
          DoctorSchedule(
            id: existing.id,
            doctorId: result.doctorId,
            scheduleDate: result.date,
            startTime: result.startTime,
            endTime: result.endTime,
            isPresent: result.isPresent,
            updatedAt: existing.updatedAt,
          ),
        );
      }
      if (!mounted) {
        return;
      }
      final doctorName = _doctorName(result.doctorId);
      _showSnack(l10n.adminSchedulesSavedSuccess(doctorName));
      await _load(controller);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminSchedulesSaveError);
    }
  }

  Future<void> _toggleAttendance(
    ActiveAccountController controller,
    DoctorSchedule schedule,
    bool value,
  ) async {
    final l10n = context.l10n;
    try {
      await _scheduleRepository(
        controller,
      ).setAttendance(schedule.id, isPresent: value);
      if (!mounted) {
        return;
      }
      final statusText = value
          ? l10n.adminSchedulesPresentYes
          : l10n.adminSchedulesPresentNo;
      _showSnack(
        l10n.adminSchedulesAttendanceUpdated(
          _doctorName(schedule.doctorId),
          statusText,
        ),
      );
      await _load(controller);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminSchedulesAttendanceError);
    }
  }

  Future<void> _confirmDelete(
    ActiveAccountController controller,
    DoctorSchedule schedule,
  ) async {
    final l10n = context.l10n;
    final name = _doctorName(schedule.doctorId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const ValueKey<String>('admin-schedule-delete-dialog'),
          icon: const Icon(Icons.delete_outline),
          title: Text(l10n.adminSchedulesDeleteTitle),
          content: Text(l10n.adminSchedulesDeleteMessage(name)),
          actions: [
            TextButton(
              key: const ValueKey<String>('admin-schedule-delete-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const ValueKey<String>('admin-schedule-delete-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.adminSchedulesDeleteConfirm),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) {
      return;
    }
    try {
      await _scheduleRepository(controller).deleteById(schedule.id);
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminSchedulesDeletedSuccess);
      await _load(controller);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminSchedulesDeleteError);
    }
  }

  String _doctorName(String doctorId) {
    for (final doctor in _doctors) {
      if (doctor.id == doctorId) {
        return doctor.fullName;
      }
    }
    return doctorId;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    final date = _selectedDate ?? _now;

    final Widget content;
    if (controller == null) {
      content = EmptyStateView(
        icon: Icons.event_available_outlined,
        title: l10n.adminSchedulesTitle,
        message: l10n.adminSchedulesEmptyMessage,
      );
    } else if (_loading) {
      content = LoadingStateView(message: l10n.adminSchedulesLoading);
    } else if (_error != null) {
      content = ErrorStateView(
        message: l10n.adminSchedulesError,
        onRetry: () => _load(controller),
      );
    } else if (_schedules.isEmpty) {
      content = EmptyStateView(
        icon: Icons.event_available_outlined,
        title: l10n.adminSchedulesEmptyTitle,
        message: l10n.adminSchedulesEmptyMessage,
      );
    } else {
      content = ListView.separated(
        key: const ValueKey<String>('admin-schedules-list'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        itemCount: _schedules.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text(
                l10n.adminSchedulesCount(_schedules.length),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }
          final schedule = _schedules[index - 1];
          return _ScheduleCard(
            schedule: schedule,
            doctorName: _doctorName(schedule.doctorId),
            onAttendanceChanged: (value) {
              _toggleAttendance(controller, schedule, value);
            },
            onEdit: () => _openForm(controller, existing: schedule),
            onDelete: () => _confirmDelete(controller, schedule),
          );
        },
      );
    }

    return Column(
      key: const ValueKey<String>('admin-schedules-page'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.adminSchedulesTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.adminSchedulesSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.adminSchedulesFilterTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'admin-schedules-date-button',
                            ),
                            onPressed: controller == null
                                ? null
                                : () => _pickDate(controller),
                            icon: const Icon(Icons.event_outlined),
                            label: Text(
                              '${l10n.adminSchedulesDateLabel}: '
                              '${ProfileLabels.date(l10n, date)}',
                            ),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'admin-schedules-time-button',
                            ),
                            onPressed: controller == null
                                ? null
                                : () => _pickTime(controller),
                            icon: const Icon(Icons.schedule_outlined),
                            label: Text(
                              '${l10n.adminSchedulesTimeLabel}: $_selectedTime',
                            ),
                          ),
                          FilledButton.icon(
                            key: const ValueKey<String>(
                              'admin-schedules-add-button',
                            ),
                            onPressed: controller == null
                                ? null
                                : () => _openForm(controller),
                            icon: const Icon(Icons.add),
                            label: Text(l10n.adminSchedulesAddButton),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.adminSchedulesListHeading(
                  ProfileLabels.date(l10n, date),
                  _selectedTime,
                ),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.schedule,
    required this.doctorName,
    required this.onAttendanceChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final DoctorSchedule schedule;
  final String doctorName;
  final ValueChanged<bool> onAttendanceChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final presentText = schedule.isPresent
        ? l10n.adminSchedulesPresentBadge
        : l10n.adminSchedulesAbsentBadge;
    final statusIcon = schedule.isPresent
        ? Icons.check_circle_outline
        : Icons.cancel_outlined;
    final statusColor = schedule.isPresent
        ? colorScheme.primary
        : colorScheme.error;

    return Card(
      key: ValueKey<String>('admin-schedule-item-${schedule.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    doctorName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SyncStatusIcon(
                  key: ValueKey<String>('sync-status-schedule-${schedule.id}'),
                  id: 'schedule-${schedule.id}',
                  status: schedule.syncStatus,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.adminSchedulesShiftValue(
                schedule.startTime,
                schedule.endTime,
              ),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 6),
            Semantics(
              label: l10n.adminSchedulesAttendanceSemantics(
                doctorName,
                presentText,
              ),
              child: Row(
                children: [
                  Icon(statusIcon, size: 18, color: statusColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      presentText,
                      key: ValueKey<String>(
                        'admin-schedule-status-${schedule.id}',
                      ),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Switch(
                    key: ValueKey<String>(
                      'admin-schedule-attendance-${schedule.id}',
                    ),
                    value: schedule.isPresent,
                    onChanged: onAttendanceChanged,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              children: [
                IconButton(
                  key: ValueKey<String>('admin-schedule-edit-${schedule.id}'),
                  tooltip: l10n.adminSchedulesEditSemantics(doctorName),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: ValueKey<String>('admin-schedule-delete-${schedule.id}'),
                  tooltip: l10n.adminSchedulesDeleteSemantics(doctorName),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleFormResult {
  const _ScheduleFormResult({
    required this.doctorId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.isPresent,
  });

  final String doctorId;
  final DateTime date;
  final String startTime;
  final String endTime;
  final bool isPresent;
}

class _ScheduleFormDialog extends StatefulWidget {
  const _ScheduleFormDialog({
    required this.doctors,
    required this.initialDate,
    this.existing,
  });

  final List<User> doctors;
  final DateTime initialDate;
  final DoctorSchedule? existing;

  @override
  State<_ScheduleFormDialog> createState() => _ScheduleFormDialogState();
}

class _ScheduleFormDialogState extends State<_ScheduleFormDialog> {
  String? _doctorId;
  late DateTime _date;
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  bool _isPresent = true;
  String? _doctorError;
  String? _timeError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _doctorId =
        existing?.doctorId ??
        (widget.doctors.isNotEmpty ? widget.doctors.first.id : null);
    _date = existing?.scheduleDate ?? widget.initialDate;
    _startController = TextEditingController(
      text: existing?.startTime ?? '08:00',
    );
    _endController = TextEditingController(text: existing?.endTime ?? '16:00');
    _isPresent = existing?.isPresent ?? true;
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: context.l10n.adminSchedulesPickDate,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  void _submit() {
    final l10n = context.l10n;
    final doctorId = _doctorId;
    final start = _startController.text.trim();
    final end = _endController.text.trim();
    String? timeError;
    if (!DoctorSchedule.isValidTime(start) ||
        !DoctorSchedule.isValidTime(end)) {
      timeError = l10n.adminSchedulesValidationTime;
    } else if (DoctorSchedule.timeToMinutes(start) >=
        DoctorSchedule.timeToMinutes(end)) {
      timeError = l10n.adminSchedulesValidationStartEnd;
    }
    setState(() {
      _doctorError = doctorId == null
          ? l10n.adminSchedulesValidationDoctor
          : null;
      _timeError = timeError;
    });
    if (_doctorError != null || _timeError != null || doctorId == null) {
      return;
    }
    Navigator.of(context).pop(
      _ScheduleFormResult(
        doctorId: doctorId,
        date: _date,
        startTime: start,
        endTime: end,
        isPresent: _isPresent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEdit = widget.existing != null;
    return AlertDialog(
      key: const ValueKey<String>('admin-schedule-dialog'),
      title: Text(
        isEdit
            ? l10n.adminSchedulesDialogEditTitle
            : l10n.adminSchedulesDialogAddTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.doctors.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(l10n.adminSchedulesNoDoctors),
              ),
            DropdownButtonFormField<String>(
              key: const ValueKey<String>('admin-schedule-doctor'),
              initialValue: _doctorId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.adminSchedulesDoctorLabel,
                errorText: _doctorError,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final doctor in widget.doctors)
                  DropdownMenuItem<String>(
                    value: doctor.id,
                    child: Text(
                      doctor.fullName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _doctorId = value),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey<String>('admin-schedule-date-button'),
              onPressed: _pickDate,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                '${l10n.adminSchedulesDateLabel}: '
                '${ProfileLabels.date(l10n, _date)}',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('admin-schedule-start-time'),
              controller: _startController,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: l10n.adminSchedulesStartTimeLabel,
                hintText: 'HH:mm',
                errorText: _timeError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('admin-schedule-end-time'),
              controller: _endController,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: l10n.adminSchedulesEndTimeLabel,
                hintText: 'HH:mm',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              key: const ValueKey<String>('admin-schedule-present'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.adminSchedulesPresentLabel),
              subtitle: Text(
                _isPresent
                    ? l10n.adminSchedulesPresentYes
                    : l10n.adminSchedulesPresentNo,
              ),
              value: _isPresent,
              onChanged: (value) => setState(() => _isPresent = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey<String>('admin-schedule-form-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey<String>('admin-schedule-form-save'),
          onPressed: _submit,
          child: Text(l10n.adminSchedulesSave),
        ),
      ],
    );
  }
}
