import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../credits/presentation/credits_providers.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../inventory/presentation/inventory_controller.dart';
import '../../warrants/domain/warrant_form_models.dart';
import '../../warrants/presentation/warrants_controller.dart';
import '../domain/sales_models.dart';
import 'sales_controller.dart';

/// Native stock-backed Quick Sale screen (`POST /api/v1/sales`) with
/// stock-only product autosuggest, optional auto-warrant creation, UUID v4
/// `Idempotency-Key` retry discipline, and `422` inline field error mapping.
class CreateSaleScreen extends ConsumerStatefulWidget {
  const CreateSaleScreen({super.key});

  @override
  ConsumerState<CreateSaleScreen> createState() => _CreateSaleScreenState();
}

class _CreateSaleScreenState extends ConsumerState<CreateSaleScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _warrantyDaysController =
      TextEditingController(text: '365');

  final List<_SaleRowControllers> _rows = <_SaleRowControllers>[
    _SaleRowControllers(),
  ];

  String _paymentMode = 'cash';
  bool _createWarrant = false;

  bool _isSubmitting = false;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};
  String? _pendingIdempotencyKey;

  Timer? _productSuggestTimer;
  int? _activeRowIndex;
  List<ProductSuggestion> _suggestions = const <ProductSuggestion>[];

  @override
  void dispose() {
    _productSuggestTimer?.cancel();
    _customerNameController.dispose();
    _phoneController.dispose();
    _warrantyDaysController.dispose();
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

  void _onProductChanged(int index, String value) {
    _rows[index].stockProductId = null;
    _markEdited();
    _productSuggestTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      if (_suggestions.isNotEmpty) {
        setState(() {
          _activeRowIndex = null;
          _suggestions = const <ProductSuggestion>[];
        });
      }
      return;
    }
    _productSuggestTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final storeId = ref.read(authControllerProvider).context?.activeStoreId;
        final results = await ref
            .read(warrantRepositoryProvider)
            .suggestProducts(
              search: trimmed,
              stockOnly: true,
              storeId: storeId,
            );
        if (!mounted) return;
        setState(() {
          _activeRowIndex = index;
          _suggestions = results;
        });
      } catch (_) {
        // Non-blocking autosuggest failure.
      }
    });
  }

  void _selectSuggestion(int index, ProductSuggestion suggestion) {
    _markEdited();
    final row = _rows[index];
    row.productNameController.text = suggestion.name;
    row.stockProductId = suggestion.stockProductId;
    setState(() {
      _activeRowIndex = null;
      _suggestions = const <ProductSuggestion>[];
    });
  }

  void _addRow() {
    _markEdited();
    setState(() => _rows.add(_SaleRowControllers()));
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    _markEdited();
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      if (_activeRowIndex == index) {
        _activeRowIndex = null;
        _suggestions = const <ProductSuggestion>[];
      } else if (_activeRowIndex != null && _activeRowIndex! > index) {
        _activeRowIndex = _activeRowIndex! - 1;
      }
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

    final drafts = _rows.map((row) {
      final qty = int.tryParse(row.quantityController.text.trim()) ?? 1;
      return SaleItemDraft(
        stockProductId: row.stockProductId,
        productName: row.productNameController.text.trim(),
        barcode: row.barcodeController.text.trim().isEmpty
            ? null
            : row.barcodeController.text.trim(),
        quantity: qty < 1 ? 1 : qty,
        serial: row.serialController.text.trim().isEmpty
            ? null
            : row.serialController.text.trim(),
      );
    }).toList(growable: false);

    final storeId = ref.read(authControllerProvider).context?.activeStoreId;
    final warrantyDays = _createWarrant
        ? (int.tryParse(_warrantyDaysController.text.trim()) ?? 365)
        : null;

    _pendingIdempotencyKey ??=
        ref.read(idempotencyKeyGeneratorProvider).generateUuidV4();

    final request = CreateSaleRequest(
      storeId: storeId,
      customerName: _customerNameController.text.trim(),
      phone: _phoneController.text.trim(),
      paymentMode: _paymentMode,
      createWarrant: _createWarrant,
      warrantyDays: warrantyDays,
      rows: drafts,
    );

    setState(() => _isSubmitting = true);
    try {
      await ref.read(salesRepositoryProvider).createSale(
            request,
            idempotencyKey: _pendingIdempotencyKey!,
          );
      if (!mounted) return;
      _pendingIdempotencyKey = null;

      ref.invalidate(salesDirectoryProvider);
      ref.invalidate(stockProductsProvider);
      ref.invalidate(warrantsDirectoryProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(creditBalancesProvider);

      setState(() => _isSubmitting = false);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sale Recorded'),
          content: const Text('Quick sale has been recorded successfully.'),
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
        _submitError = 'Unable to record sale right now. Please retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Quick Sale')),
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
                        Text('Sale Items (${_rows.length})',
                            style: textTheme.titleMedium),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _isSubmitting ? null : _addRow,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Item'),
                        ),
                      ],
                    ),
                    for (var i = 0; i < _rows.length; i++) ...[
                      if (i > 0) const Divider(height: 24),
                      _buildRow(context, i),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              EwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer & Payment', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _customerNameController,
                      onChanged: (_) => _markEdited(),
                      decoration: InputDecoration(
                        labelText: 'Customer Name (Optional)',
                        errorText: _fieldError('customer_name'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => _markEdited(),
                      decoration: InputDecoration(
                        labelText: 'Phone Number (Optional)',
                        errorText: _fieldError('phone'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Payment Mode', style: textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final mode in const <String>[
                          'cash',
                          'mobile_money',
                          'bank',
                          'card',
                        ])
                          ChoiceChip(
                            label: Text(mode.replaceAll('_', ' ').toUpperCase()),
                            selected: _paymentMode == mode,
                            onSelected: _isSubmitting
                                ? null
                                : (_) {
                                    _markEdited();
                                    setState(() => _paymentMode = mode);
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Also Issue Warrant'),
                      subtitle: const Text(
                        'Automatically generate a warranty certificate for this sale.',
                      ),
                      value: _createWarrant,
                      onChanged: _isSubmitting
                          ? null
                          : (val) {
                              _markEdited();
                              setState(() => _createWarrant = val);
                            },
                    ),
                    if (_createWarrant) ...[
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _warrantyDaysController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => _markEdited(),
                        decoration: InputDecoration(
                          labelText: 'Warranty Days',
                          errorText: _fieldError('warranty_days'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              EwPrimaryButton(
                label: 'Complete Sale',
                icon: Icons.point_of_sale_rounded,
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, int index) {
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
                tooltip: 'Remove sale row ${index + 1}',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: AppColors.error,
                onPressed: _isSubmitting ? null : () => _removeRow(index),
              ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: row.productNameController,
          onChanged: (v) => _onProductChanged(index, v),
          decoration: InputDecoration(
            labelText: 'Stock Product Name *',
            errorText: _fieldError('rows.$index.product_name'),
          ),
          validator: (v) {
            final hasName = v != null && v.trim().isNotEmpty;
            final hasBarcode = row.barcodeController.text.trim().isNotEmpty;
            if (!hasName && !hasBarcode && row.stockProductId == null) {
              return 'Enter product name or barcode.';
            }
            return null;
          },
        ),
        if (_activeRowIndex == index && _suggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: _suggestions
                  .take(4)
                  .map(
                    (s) => ListTile(
                      dense: true,
                      title: Text(s.name),
                      subtitle: s.unitPrice != null
                          ? Text('TZS ${s.unitPrice!.toStringAsFixed(0)}')
                          : null,
                      onTap: () => _selectSuggestion(index, s),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ],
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
                controller: row.serialController,
                onChanged: (_) => _markEdited(),
                decoration: const InputDecoration(labelText: 'Serial / IMEI'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: row.barcodeController,
          onChanged: (_) => _markEdited(),
          decoration: const InputDecoration(labelText: 'Barcode (Optional)'),
        ),
      ],
    );
  }
}

class _SaleRowControllers {
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController serialController = TextEditingController();
  final TextEditingController barcodeController = TextEditingController();
  int? stockProductId;

  void dispose() {
    productNameController.dispose();
    quantityController.dispose();
    serialController.dispose();
    barcodeController.dispose();
  }
}
