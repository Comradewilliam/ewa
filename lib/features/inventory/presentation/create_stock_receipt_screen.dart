import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../domain/inventory_models.dart';
import 'inventory_controller.dart';

/// Native Stock Receipt screen (`POST /api/v1/stock/receipts`) with UUID v4
/// `Idempotency-Key` retry discipline, `422` inline field errors, and Cashier
/// cost-field isolation.
class CreateStockReceiptScreen extends ConsumerStatefulWidget {
  const CreateStockReceiptScreen({super.key});

  @override
  ConsumerState<CreateStockReceiptScreen> createState() =>
      _CreateStockReceiptScreenState();
}

class _CreateStockReceiptScreenState
    extends ConsumerState<CreateStockReceiptScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final List<_StockReceiptRowControllers> _rows = <_StockReceiptRowControllers>[
    _StockReceiptRowControllers(),
  ];

  bool _isSubmitting = false;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};
  String? _pendingIdempotencyKey;

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _markEdited() {
    _pendingIdempotencyKey = null;
    if (_fieldErrors.isNotEmpty || _submitError != null) {
      setState(() {
        _fieldErrors = const <String, List<String>>{};
        _submitError = null;
      });
    }
  }

  void _addRow() {
    _markEdited();
    setState(() => _rows.add(_StockReceiptRowControllers()));
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    _markEdited();
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  String? _fieldError(String key) {
    final errors = _fieldErrors[key];
    return errors != null && errors.isNotEmpty ? errors.first : null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, List<String>>{};
    });
    if (!_formKey.currentState!.validate()) return;

    final authState = ref.read(authControllerProvider);
    final isCashier = authState.role == FoundationUserRole.cashier;
    final storeId = authState.context?.activeStoreId;

    final drafts = _rows.map((row) {
      final qty = int.tryParse(row.quantityController.text.trim()) ?? 1;
      final unitPrice = isCashier || row.unitPriceController.text.trim().isEmpty
          ? null
          : double.tryParse(row.unitPriceController.text.trim());
      final sellingPrice = row.sellingPriceController.text.trim().isEmpty
          ? null
          : double.tryParse(row.sellingPriceController.text.trim());
      return StockReceiptRowDraft(
        productName: row.productNameController.text.trim(),
        quantity: qty < 1 ? 1 : qty,
        unitPrice: unitPrice,
        sellingPrice: sellingPrice,
        barcode: row.barcodeController.text.trim().isEmpty
            ? null
            : row.barcodeController.text.trim(),
      );
    }).toList(growable: false);

    _pendingIdempotencyKey ??=
        ref.read(idempotencyKeyGeneratorProvider).generateUuidV4();

    final request = StockReceiptCreateRequest(
      storeId: storeId,
      rows: drafts,
    );

    setState(() => _isSubmitting = true);
    try {
      await ref.read(inventoryRepositoryProvider).createStockReceipt(
            request,
            idempotencyKey: _pendingIdempotencyKey!,
          );
      if (!mounted) return;
      _pendingIdempotencyKey = null;
      ref.invalidate(stockProductsProvider);
      ref.invalidate(dashboardDataProvider);
      setState(() => _isSubmitting = false);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Stock Receipt Recorded'),
          content: Text(
            'Added ${drafts.length} stock item row(s) successfully.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                if (mounted) Navigator.of(context).pop(true);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } on ValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = error.message;
        _fieldErrors = error.fields;
      });
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Unable to save stock receipt right now. Please retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCashier =
        ref.watch(authControllerProvider).role == FoundationUserRole.cashier;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Stock Receipt')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              if (_submitError != null) ...[
                EwCard(
                  backgroundColor: AppColors.errorSoft,
                  borderColor: AppColors.error.withValues(alpha: 0.35),
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _submitError!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              EwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Stock Items (${_rows.length})',
                            style: textTheme.titleMedium),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _isSubmitting ? null : _addRow,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Row'),
                        ),
                      ],
                    ),
                    for (var i = 0; i < _rows.length; i++) ...[
                      if (i > 0) const Divider(height: 24),
                      _buildRow(context, i, isCashier: isCashier),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              EwPrimaryButton(
                label: 'Save Stock Receipt',
                icon: Icons.inventory_2_rounded,
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    int index, {
    required bool isCashier,
  }) {
    final row = _rows[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Item ${index + 1}',
                style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            if (_rows.length > 1)
              IconButton(
                tooltip: 'Remove stock row ${index + 1}',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: AppColors.error,
                onPressed: _isSubmitting ? null : () => _removeRow(index),
              ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: row.productNameController,
          onChanged: (_) => _markEdited(),
          decoration: InputDecoration(
            labelText: 'Product Name *',
            errorText: _fieldError('rows.$index.product_name'),
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Product name is required.' : null,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: row.quantityController,
                keyboardType: TextInputType.number,
                onChanged: (_) => _markEdited(),
                decoration: InputDecoration(
                  labelText: 'Qty *',
                  errorText: _fieldError('rows.$index.quantity'),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v?.trim() ?? '');
                  return (parsed == null || parsed < 1) ? 'Min 1' : null;
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: row.barcodeController,
                onChanged: (_) => _markEdited(),
                decoration: const InputDecoration(labelText: 'Barcode'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (!isCashier) ...[
              Expanded(
                child: TextFormField(
                  controller: row.unitPriceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => _markEdited(),
                  decoration: InputDecoration(
                    labelText: 'Unit Cost (TZS)',
                    errorText: _fieldError('rows.$index.unit_price'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: TextFormField(
                controller: row.sellingPriceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _markEdited(),
                decoration: InputDecoration(
                  labelText: 'Selling Price (TZS)',
                  errorText: _fieldError('rows.$index.selling_price'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StockReceiptRowControllers {
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController unitPriceController = TextEditingController();
  final TextEditingController sellingPriceController = TextEditingController();
  final TextEditingController barcodeController = TextEditingController();

  void dispose() {
    productNameController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
    sellingPriceController.dispose();
    barcodeController.dispose();
  }
}
