import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../app/providers/sync_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sync_status_icon.dart';
import '../../data/models/medicine_stock.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/medicine_stock_repository.dart';
import '../../data/sync/sync_controller.dart';

/// Halaman admin untuk mengelola stok obat rumah sakit.
class AdminStockPage extends StatefulWidget {
  const AdminStockPage({super.key});

  @override
  State<AdminStockPage> createState() => _AdminStockPageState();
}

class _AdminStockPageState extends State<AdminStockPage> {
  bool _started = false;
  bool _loading = false;
  SyncState? _lastSyncState;
  Object? _error;
  List<MedicineStock> _stocks = const <MedicineStock>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ActiveAccountScope.maybeOf(context);
    final syncState = SyncScope.maybeOf(context)?.state;
    if (!_started) {
      _started = true;
      _lastSyncState = syncState;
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

  MedicineStockRepository _repository(ActiveAccountController controller) {
    return MedicineStockRepository(controller.database);
  }

  Future<void> _load(ActiveAccountController controller) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stocks = await _repository(controller).listAll();
      if (!mounted) {
        return;
      }
      setState(() {
        _stocks = stocks;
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

  Future<void> _openForm(
    ActiveAccountController controller, {
    MedicineStock? existing,
  }) async {
    final result = await showDialog<_StockFormResult>(
      context: context,
      builder: (_) => _StockFormDialog(existing: existing),
    );
    if (!mounted || result == null) {
      return;
    }
    final l10n = context.l10n;
    try {
      final repository = _repository(controller);
      if (existing == null) {
        final created = await repository.createStock(
          medicineName: result.name,
          quantity: result.quantity,
          unit: result.unit,
          minimumQuantity: result.minimumQuantity,
        );
        if (!mounted) {
          return;
        }
        _showSnack(l10n.adminStockCreatedSuccess(created.medicineName));
      } else {
        final updated = await repository.updateStock(
          existing.copyWith(
            medicineName: result.name,
            quantity: result.quantity,
            unit: result.unit,
            minimumQuantity: result.minimumQuantity,
          ),
        );
        if (!mounted) {
          return;
        }
        _showSnack(l10n.adminStockUpdatedSuccess(updated.medicineName));
      }
      await _load(controller);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminStockSaveError);
    }
  }

  Future<void> _adjust(
    ActiveAccountController controller,
    MedicineStock stock,
    int delta,
  ) async {
    final l10n = context.l10n;
    try {
      await _repository(controller).adjustQuantity(stock.id, delta);
      if (!mounted) {
        return;
      }
      await _load(controller);
    } on ArgumentError {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminStockInsufficientMessage);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminStockAdjustError);
    }
  }

  Future<void> _confirmDelete(
    ActiveAccountController controller,
    MedicineStock stock,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const ValueKey<String>('admin-stock-delete-dialog'),
          icon: const Icon(Icons.delete_outline),
          title: Text(l10n.adminStockDeleteTitle),
          content: Text(l10n.adminStockDeleteMessage(stock.medicineName)),
          actions: [
            TextButton(
              key: const ValueKey<String>('admin-stock-delete-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const ValueKey<String>('admin-stock-delete-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.adminStockDeleteConfirm),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) {
      return;
    }
    try {
      await _repository(controller).deleteById(stock.id);
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminStockDeletedSuccess(stock.medicineName));
      await _load(controller);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack(l10n.adminStockDeleteError);
    }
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

    final Widget content;
    if (controller == null) {
      content = EmptyStateView(
        icon: Icons.inventory_2_outlined,
        title: l10n.adminStockTitle,
        message: l10n.adminStockEmptyMessage,
      );
    } else if (_loading) {
      content = LoadingStateView(message: l10n.adminStockLoading);
    } else if (_error != null) {
      content = ErrorStateView(
        message: l10n.adminStockError,
        onRetry: () => _load(controller),
      );
    } else if (_stocks.isEmpty) {
      content = EmptyStateView(
        icon: Icons.inventory_2_outlined,
        title: l10n.adminStockEmptyTitle,
        message: l10n.adminStockEmptyMessage,
      );
    } else {
      content = ListView.separated(
        key: const ValueKey<String>('admin-stock-list'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        itemCount: _stocks.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final stock = _stocks[index];
          return _StockCard(
            stock: stock,
            onIncrease: () => _adjust(controller, stock, 1),
            onDecrease: () => _adjust(controller, stock, -1),
            onEdit: () => _openForm(controller, existing: stock),
            onDelete: () => _confirmDelete(controller, stock),
          );
        },
      );
    }

    return Column(
      key: const ValueKey<String>('admin-stock-page'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.adminStockTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.adminStockSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const ValueKey<String>('admin-stock-add-button'),
                  onPressed: controller == null
                      ? null
                      : () => _openForm(controller),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.adminStockAddButton),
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

class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.stock,
    required this.onIncrease,
    required this.onDecrease,
    required this.onEdit,
    required this.onDelete,
  });

  final MedicineStock stock;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final low = stock.isLowStock;
    final statusText = low
        ? l10n.adminStockLowBadge
        : l10n.adminStockNormalBadge;
    final statusIcon = low
        ? Icons.warning_amber_rounded
        : Icons.check_circle_outline;
    final statusColor = low ? colorScheme.error : colorScheme.primary;

    return Card(
      key: ValueKey<String>('admin-stock-item-${stock.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              stock.medicineName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SyncStatusIcon(
                            key: ValueKey<String>(
                              'sync-status-stock-${stock.id}',
                            ),
                            id: 'stock-${stock.id}',
                            status: stock.syncStatus,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.adminStockQuantityValue(
                          stock.quantity,
                          stock.unit,
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        l10n.adminStockMinimumValue(
                          stock.minimumQuantity,
                          stock.unit,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: statusText,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 16, color: statusColor),
                            const SizedBox(width: 4),
                            Text(
                              statusText,
                              key: ValueKey<String>(
                                'admin-stock-status-${stock.id}',
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                IconButton(
                  key: ValueKey<String>('admin-stock-decrease-${stock.id}'),
                  tooltip: l10n.adminStockDecreaseSemantics(stock.medicineName),
                  onPressed: onDecrease,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                IconButton(
                  key: ValueKey<String>('admin-stock-increase-${stock.id}'),
                  tooltip: l10n.adminStockIncreaseSemantics(stock.medicineName),
                  onPressed: onIncrease,
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  key: ValueKey<String>('admin-stock-edit-${stock.id}'),
                  tooltip: l10n.adminStockEditSemantics(stock.medicineName),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: ValueKey<String>('admin-stock-delete-${stock.id}'),
                  tooltip: l10n.adminStockDeleteSemantics(stock.medicineName),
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

class _StockFormResult {
  const _StockFormResult({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.minimumQuantity,
  });

  final String name;
  final int quantity;
  final String unit;
  final int minimumQuantity;
}

class _StockFormDialog extends StatefulWidget {
  const _StockFormDialog({this.existing});

  final MedicineStock? existing;

  @override
  State<_StockFormDialog> createState() => _StockFormDialogState();
}

class _StockFormDialogState extends State<_StockFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _minimumController;
  String? _nameError;
  String? _quantityError;
  String? _unitError;
  String? _minimumError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.medicineName ?? '');
    _quantityController = TextEditingController(
      text: existing?.quantity.toString() ?? '',
    );
    _unitController = TextEditingController(text: existing?.unit ?? '');
    _minimumController = TextEditingController(
      text: existing?.minimumQuantity.toString() ?? '0',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _minimumController.dispose();
    super.dispose();
  }

  int? _parseNonNegativeInt(String raw) {
    final value = int.tryParse(raw.trim());
    if (value == null || value < 0) {
      return null;
    }
    return value;
  }

  void _submit() {
    final l10n = context.l10n;
    final name = _nameController.text.trim();
    final unit = _unitController.text.trim();
    final quantity = _parseNonNegativeInt(_quantityController.text);
    final minimum = _parseNonNegativeInt(_minimumController.text);
    setState(() {
      _nameError = name.isEmpty ? l10n.adminStockValidationName : null;
      _unitError = unit.isEmpty ? l10n.adminStockValidationUnit : null;
      _quantityError = quantity == null
          ? l10n.adminStockValidationQuantity
          : null;
      _minimumError = minimum == null ? l10n.adminStockValidationMinimum : null;
    });
    if (_nameError != null ||
        _unitError != null ||
        _quantityError != null ||
        _minimumError != null) {
      return;
    }
    Navigator.of(context).pop(
      _StockFormResult(
        name: name,
        quantity: quantity!,
        unit: unit,
        minimumQuantity: minimum!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEdit = widget.existing != null;
    return AlertDialog(
      key: const ValueKey<String>('admin-stock-dialog'),
      title: Text(
        isEdit ? l10n.adminStockDialogEditTitle : l10n.adminStockDialogAddTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey<String>('admin-stock-name'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.adminStockNameLabel,
                hintText: l10n.adminStockNameHint,
                errorText: _nameError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('admin-stock-quantity'),
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.adminStockQuantityLabel,
                errorText: _quantityError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('admin-stock-unit'),
              controller: _unitController,
              decoration: InputDecoration(
                labelText: l10n.adminStockUnitLabel,
                hintText: l10n.adminStockUnitHint,
                errorText: _unitError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('admin-stock-minimum'),
              controller: _minimumController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.adminStockMinimumLabel,
                errorText: _minimumError,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey<String>('admin-stock-form-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey<String>('admin-stock-form-save'),
          onPressed: _submit,
          child: Text(l10n.adminStockSave),
        ),
      ],
    );
  }
}
