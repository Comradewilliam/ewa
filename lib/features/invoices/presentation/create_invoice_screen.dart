import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../domain/invoice_models.dart';
import 'invoices_controller.dart';

/// Native Create Invoice / Receipt / Proforma screen (`POST /api/v1/invoices`)
/// with UUID v4 `Idempotency-Key` retry discipline and `422` inline field errors.
class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  ConsumerState<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final List<_InvoiceRowControllers> _rows = <_InvoiceRowControllers>[
    _InvoiceRowControllers(),
  ];

  String _documentType = 'invoice';
  String _notificationMode = 'sms';

  bool _isSubmitting = false;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};
  String? _pendingIdempotencyKey;

  @override
  void dispose() {
    _customerNameController.dispose();
    _phoneController.dispose();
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
    setState(() => _rows.add(_InvoiceRowControllers()));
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

    final drafts = _rows.map((row) {
      final qty = int.tryParse(row.quantityController.text.trim()) ?? 1;
      final price = double.tryParse(row.unitPriceController.text.trim()) ?? 0;
      return InvoiceRowDraft(
        productName: row.productNameController.text.trim(),
        quantity: qty < 1 ? 1 : qty,
        unitPrice: price,
        description: row.descriptionController.text.trim().isEmpty
            ? null
            : row.descriptionController.text.trim(),
      );
    }).toList(growable: false);

    final storeId = ref.read(authControllerProvider).context?.activeStoreId;
    _pendingIdempotencyKey ??=
        ref.read(idempotencyKeyGeneratorProvider).generateUuidV4();

    final request = CreateInvoiceRequest(
      storeId: storeId,
      documentType: _documentType,
      customerName: _customerNameController.text.trim(),
      phone: _phoneController.text.trim(),
      notificationMode: _notificationMode,
      rows: drafts,
    );

    setState(() => _isSubmitting = true);
    try {
      final result = await ref.read(invoiceRepositoryProvider).createInvoice(
            request,
            idempotencyKey: _pendingIdempotencyKey!,
          );
      if (!mounted) return;
      _pendingIdempotencyKey = null;
      ref.invalidate(invoicesDirectoryProvider);
      ref.invalidate(dashboardDataProvider);
      setState(() => _isSubmitting = false);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Document Created'),
          content: Text(
            result.documentNumber != null && result.documentNumber!.isNotEmpty
                ? '${_documentType.toUpperCase()} #${result.documentNumber} created successfully.'
                : '${_documentType.toUpperCase()} created successfully.',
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
        _submitError = 'Unable to create document right now. Please retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Create Invoice')),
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
                    Text('Document Type', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final type in const <String>[
                          'invoice',
                          'receipt',
                          'proforma',
                        ])
                          ChoiceChip(
                            label: Text(type.toUpperCase()),
                            selected: _documentType == type,
                            onSelected: _isSubmitting
                                ? null
                                : (_) {
                                    _markEdited();
                                    setState(() => _documentType = type);
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customerNameController,
                      onChanged: (_) => _markEdited(),
                      decoration: InputDecoration(
                        labelText: 'Customer Name *',
                        errorText: _fieldError('customer_name'),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Customer name is required.'
                          : null,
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
                    Text('Notification Channel', style: textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('SMS'),
                          selected: _notificationMode == 'sms',
                          onSelected: _isSubmitting
                              ? null
                              : (_) {
                                  _markEdited();
                                  setState(() => _notificationMode = 'sms');
                                },
                        ),
                        ChoiceChip(
                          label: const Text('WhatsApp'),
                          selected: _notificationMode == 'whatsapp',
                          onSelected: _isSubmitting
                              ? null
                              : (_) {
                                  _markEdited();
                                  setState(
                                    () => _notificationMode = 'whatsapp',
                                  );
                                },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              EwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Line Items (${_rows.length})',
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
              const SizedBox(height: 20),
              EwPrimaryButton(
                label: 'Create Document',
                icon: Icons.receipt_long_rounded,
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
                tooltip: 'Remove line item ${index + 1}',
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
            labelText: 'Product / Service Name *',
            errorText: _fieldError('rows.$index.product_name'),
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Item name is required.' : null,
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
                controller: row.unitPriceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _markEdited(),
                decoration: InputDecoration(
                  labelText: 'Unit Price (TZS) *',
                  errorText: _fieldError('rows.$index.unit_price'),
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  return (parsed == null || parsed < 0)
                      ? 'Valid price required'
                      : null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: row.descriptionController,
          onChanged: (_) => _markEdited(),
          decoration: const InputDecoration(labelText: 'Description (Optional)'),
        ),
      ],
    );
  }
}

class _InvoiceRowControllers {
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController unitPriceController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  void dispose() {
    productNameController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
    descriptionController.dispose();
  }
}
