import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/endpoint_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../credits/presentation/credits_providers.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../web_session/presentation/web_session_providers.dart';
import '../domain/warrant_form_models.dart';
import 'warrants_controller.dart';

/// Native Warrant Issuance flow (`GET /warrants/form-options` + `POST /warrants`).
///
/// Enforces:
/// - Single-flight submission with UUID v4 `Idempotency-Key` preserved across
///   network/timeout retries and regenerated only when inputs change.
/// - Strict omission of `store_id` when `activeStoreId == null`.
/// - Pure Dart sanitized plain-text preview for `terms_html`.
/// - Inline `422 validation_failed` field error mapping.
/// - Zero `buying_price` / `purchase_price` exposure.
class CreateWarrantScreen extends ConsumerStatefulWidget {
  const CreateWarrantScreen({super.key});

  /// Validates Tanzania phone formats (`06XXXXXXXX`, `07XXXXXXXX`,
  /// `2556XXXXXXXX`, `2557XXXXXXXX`, `+2556XXXXXXXX`, `+2557XXXXXXXX`).
  static bool isValidTanzaniaPhone(String raw) {
    final compact = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    return RegExp(r'^(?:\+?255|0)[67]\d{8}$').hasMatch(compact);
  }

  @override
  ConsumerState<CreateWarrantScreen> createState() =>
      _CreateWarrantScreenState();
}

class _CreateWarrantScreenState extends ConsumerState<CreateWarrantScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final List<_EditableItemRow> _rows = <_EditableItemRow>[_EditableItemRow()];

  WarrantFormOptions? _formOptions;
  bool _isLoadingOptions = true;
  AppException? _optionsError;

  int _selectedWarrantyDays = 365;
  bool _recordAsSale = false;
  String _notificationMode = 'sms';
  bool _existingCustomer = false;

  bool _isSubmitting = false;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};

  /// Preserved across retries of the same form state; cleared only when the
  /// user modifies any field or starts a fresh warrant.
  String? _pendingIdempotencyKey;

  Timer? _customerSuggestTimer;
  List<CustomerSuggestion> _customerSuggestions = const <CustomerSuggestion>[];

  Timer? _productSuggestTimer;
  int? _activeProductRowIndex;
  List<ProductSuggestion> _productSuggestions = const <ProductSuggestion>[];

  @override
  void initState() {
    super.initState();
    _loadFormOptions();
  }

  @override
  void dispose() {
    _customerSuggestTimer?.cancel();
    _productSuggestTimer?.cancel();
    _customerNameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _markFormEdited() {
    _pendingIdempotencyKey = null;
    if (_fieldErrors.isNotEmpty || _submitError != null) {
      setState(() {
        _fieldErrors = const <String, List<String>>{};
        _submitError = null;
      });
    }
  }

  Future<void> _loadFormOptions() async {
    setState(() {
      _isLoadingOptions = true;
      _optionsError = null;
    });

    try {
      final storeId = ref.read(authControllerProvider).context?.activeStoreId;
      final options = await ref
          .read(warrantRepositoryProvider)
          .fetchFormOptions(storeId: storeId);
      if (!mounted) return;
      setState(() {
        _formOptions = options;
        _selectedWarrantyDays = options.defaultWarrantyDays;
        _recordAsSale = options.recordAsSaleDefault;
        _notificationMode = _normalizeNotificationMode(
          options.notificationMode,
          whatsappEnabled: options.whatsappEnabled,
        );
        _isLoadingOptions = false;
      });
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _optionsError = error;
        _isLoadingOptions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _optionsError = const ServerException(
          message: 'Unable to load warrant form options. Please try again.',
          code: 'form_options_failed',
        );
        _isLoadingOptions = false;
      });
    }
  }

  static String _normalizeNotificationMode(
    String raw, {
    required bool whatsappEnabled,
  }) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'sms_whatsapp' && whatsappEnabled) return 'sms_whatsapp';
    if (lower == 'whatsapp' && whatsappEnabled) return 'whatsapp';
    if (lower == 'none') return 'none';
    return 'sms';
  }

  void _onCustomerNameChanged(String value) {
    _existingCustomer = false;
    _markFormEdited();
    _customerSuggestTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      if (_customerSuggestions.isNotEmpty) {
        setState(() => _customerSuggestions = const <CustomerSuggestion>[]);
      }
      return;
    }
    _customerSuggestTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final storeId = ref.read(authControllerProvider).context?.activeStoreId;
        final suggestions = await ref
            .read(warrantRepositoryProvider)
            .suggestCustomers(search: trimmed, storeId: storeId);
        if (!mounted) return;
        setState(() => _customerSuggestions = suggestions);
      } catch (_) {
        // Non-blocking autosuggest failure.
      }
    });
  }

  void _selectCustomerSuggestion(CustomerSuggestion suggestion) {
    _markFormEdited();
    _customerNameController.text = suggestion.name;
    if (suggestion.phone != null && suggestion.phone!.isNotEmpty) {
      _phoneController.text = suggestion.phone!;
    }
    setState(() {
      _existingCustomer = true;
      _customerSuggestions = const <CustomerSuggestion>[];
    });
  }

  void _onProductNameChanged(int rowIndex, String value) {
    _rows[rowIndex].stockProductId = null;
    _markFormEdited();
    _productSuggestTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      if (_productSuggestions.isNotEmpty) {
        setState(() {
          _activeProductRowIndex = null;
          _productSuggestions = const <ProductSuggestion>[];
        });
      }
      return;
    }
    _productSuggestTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final storeId = ref.read(authControllerProvider).context?.activeStoreId;
        final suggestions = await ref
            .read(warrantRepositoryProvider)
            .suggestProducts(search: trimmed, storeId: storeId);
        if (!mounted) return;
        setState(() {
          _activeProductRowIndex = rowIndex;
          _productSuggestions = suggestions;
        });
      } catch (_) {
        // Non-blocking autosuggest failure.
      }
    });
  }

  void _selectProductSuggestion(int rowIndex, ProductSuggestion suggestion) {
    _markFormEdited();
    final row = _rows[rowIndex];
    row.productNameController.text = suggestion.name;
    row.stockProductId = suggestion.stockProductId;
    if (suggestion.unitPrice != null) {
      final p = suggestion.unitPrice!;
      row.priceController.text =
          p.truncateToDouble() == p ? p.toInt().toString() : p.toString();
    }
    setState(() {
      _activeProductRowIndex = null;
      _productSuggestions = const <ProductSuggestion>[];
    });
  }

  void _addRow() {
    _markFormEdited();
    setState(() => _rows.add(_EditableItemRow()));
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    _markFormEdited();
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      if (_activeProductRowIndex == index) {
        _activeProductRowIndex = null;
        _productSuggestions = const <ProductSuggestion>[];
      } else if (_activeProductRowIndex != null &&
          _activeProductRowIndex! > index) {
        _activeProductRowIndex = _activeProductRowIndex! - 1;
      }
    });
  }

  String? _fieldError(String key) {
    final direct = _fieldErrors[key];
    if (direct != null && direct.isNotEmpty) return direct.first;
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, List<String>>{};
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final itemDrafts = <WarrantItemDraft>[];
    for (final row in _rows) {
      final quantity = int.tryParse(row.quantityController.text.trim()) ?? 1;
      final rawPrice = row.priceController.text.trim();
      final price = rawPrice.isEmpty ? null : double.tryParse(rawPrice);
      itemDrafts.add(
        WarrantItemDraft(
          productName: row.productNameController.text.trim(),
          serialNumber: row.serialController.text.trim().isEmpty
              ? null
              : row.serialController.text.trim(),
          quantity: quantity < 1 ? 1 : quantity,
          unitPrice: price,
          stockProductId: row.stockProductId,
        ),
      );
    }

    final authState = ref.read(authControllerProvider);
    final storeId = authState.context?.activeStoreId;

    // Generate ONE UUID v4 Idempotency-Key per submission attempt and reuse it
    // verbatim on retries until the user edits form inputs.
    _pendingIdempotencyKey ??=
        ref.read(idempotencyKeyGeneratorProvider).generateUuidV4();

    final request = CreateWarrantRequest(
      customerName: _customerNameController.text.trim(),
      phone: _phoneController.text.trim(),
      warrantyDays: _selectedWarrantyDays,
      rows: itemDrafts,
      storeId: storeId,
      recordAsSale: _recordAsSale,
      notificationMode: _notificationMode,
      termsHtml: _formOptions?.termsHtml,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      existingCustomer: _existingCustomer,
    );

    setState(() => _isSubmitting = true);
    try {
      final result = await ref.read(warrantRepositoryProvider).createWarrant(
            request,
            idempotencyKey: _pendingIdempotencyKey!,
          );
      if (!mounted) return;

      // Clear key only after confirmed success.
      _pendingIdempotencyKey = null;

      // Invalidate live providers so list, KPIs, and credit balances refresh.
      ref.invalidate(warrantsDirectoryProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(creditBalancesProvider);

      setState(() => _isSubmitting = false);
      await _showSuccessDialog(result);
    } on ValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = error.message;
        _fieldErrors = error.fields;
      });
    } on AppException catch (error) {
      if (!mounted) return;
      // Preserve _pendingIdempotencyKey so user retry sends the exact same key.
      setState(() {
        _isSubmitting = false;
        _submitError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Unable to issue warrant right now. Please retry.';
      });
    }
  }

  Future<void> _showSuccessDialog(CreatedWarrantResult result) async {
    final isOwner =
        ref.read(authControllerProvider).role == FoundationUserRole.businessOwner;
    final canOpenPortal = isOwner &&
        result.uuid != null &&
        EndpointPolicy.isValidUuid(result.uuid);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Warrant Issued'),
        content: Text(
          result.number != null && result.number!.isNotEmpty
              ? 'Warranty certificate ${result.number} has been issued successfully.'
              : 'Warranty certificate has been issued successfully.',
        ),
        actions: [
          if (canOpenPortal)
            TextButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                try {
                  if (mounted) {
                    await ref.read(inAppPortalHandoffServiceProvider).openModule(
                          context,
                          module: 'view-warrant',
                          title: 'Warranty Certificate',
                          resource: result.uuid!,
                        );
                  }
                } catch (_) {
                  // Ignore portal errors after closing dialog.
                }
                if (mounted) Navigator.of(context).pop(true);
              },
              icon: const Icon(Icons.description_outlined, size: 16),
              label: const Text('View / Export Certificate'),
            ),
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue Warrant'),
      ),
      body: SafeArea(
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingOptions) {
      return const EwLoadingIndicator(
        message: 'Loading warrant form options...',
      );
    }

    if (_optionsError != null) {
      return EwErrorStateView(
        title: _optionsError is ForbiddenException
            ? 'Warrant Issuance Restricted'
            : 'Unable to Load Form Options',
        message: _optionsError!.message,
        icon: _optionsError is ForbiddenException
            ? Icons.lock_outline_rounded
            : Icons.error_outline_rounded,
        onRetry: _loadFormOptions,
      );
    }

    final options = _formOptions!;
    final textTheme = Theme.of(context).textTheme;
    final plainTerms = options.plainTermsText;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          if (options.isOutOfWarrantCredits) ...[
            EwCard(
              backgroundColor: AppColors.warningSoft,
              borderColor: AppColors.warning,
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Out of Warrant Credits',
                          style: textTheme.titleSmall?.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Your business currently has 0 warrant credits. Submission may be rejected until credits are topped up.',
                          style: textTheme.bodyMedium?.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_submitError != null) ...[
            EwCard(
              backgroundColor: AppColors.errorSoft,
              borderColor: AppColors.error.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _submitError!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Customer Section
          EwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Customer Details', style: textTheme.titleMedium),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _customerNameController,
                  textInputAction: TextInputAction.next,
                  onChanged: _onCustomerNameChanged,
                  decoration: InputDecoration(
                    labelText: 'Customer Name *',
                    hintText: 'e.g. Amina Juma',
                    errorText: _fieldError('customer_name'),
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Customer name is required.';
                    }
                    return null;
                  },
                ),
                if (_customerSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: _customerSuggestions
                          .take(4)
                          .map(
                            (s) => ListTile(
                              dense: true,
                              title: Text(s.name),
                              subtitle: s.phone != null ? Text(s.phone!) : null,
                              onTap: () => _selectCustomerSuggestion(s),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _markFormEdited(),
                  decoration: InputDecoration(
                    labelText: 'Phone Number *',
                    hintText: '07XXXXXXXX or +2557XXXXXXXX',
                    errorText: _fieldError('phone'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return 'Phone number is required.';
                    }
                    if (!CreateWarrantScreen.isValidTanzaniaPhone(text)) {
                      return 'Enter a valid Tanzania phone (06/07/+255).';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Multi-Row Items Section
          EwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Items (${_rows.length})', style: textTheme.titleMedium),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _isSubmitting ? null : _addRow,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Item'),
                    ),
                  ],
                ),
                if (_fieldError('rows') != null) ...[
                  Text(
                    _fieldError('rows')!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                for (var i = 0; i < _rows.length; i++) ...[
                  if (i > 0) const Divider(height: 24),
                  _buildItemRow(context, i),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Warranty Period & Options Section
          EwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Warranty Period', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: options.warrantyPeriods.map((period) {
                    final selected = period.days == _selectedWarrantyDays;
                    return ChoiceChip(
                      label: Text(period.label),
                      selected: selected,
                      onSelected: _isSubmitting
                          ? null
                          : (_) {
                              _markFormEdited();
                              setState(() => _selectedWarrantyDays = period.days);
                            },
                    );
                  }).toList(growable: false),
                ),
                if (_fieldError('warranty_days') != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _fieldError('warranty_days')!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Record as Sale'),
                  subtitle: const Text(
                    'Also log this warranty issuance as a sale entry.',
                  ),
                  value: _recordAsSale,
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          _markFormEdited();
                          setState(() => _recordAsSale = value);
                        },
                ),
                const SizedBox(height: 8),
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
                              _markFormEdited();
                              setState(() => _notificationMode = 'sms');
                            },
                    ),
                    if (options.whatsappEnabled) ...[
                      ChoiceChip(
                        label: const Text('WhatsApp'),
                        selected: _notificationMode == 'whatsapp',
                        onSelected: _isSubmitting
                            ? null
                            : (_) {
                                _markFormEdited();
                                setState(() => _notificationMode = 'whatsapp');
                              },
                      ),
                      ChoiceChip(
                        label: const Text('SMS + WhatsApp'),
                        selected: _notificationMode == 'sms_whatsapp',
                        onSelected: _isSubmitting
                            ? null
                            : (_) {
                                _markFormEdited();
                                setState(
                                  () => _notificationMode = 'sms_whatsapp',
                                );
                              },
                      ),
                    ],
                    ChoiceChip(
                      label: const Text('None'),
                      selected: _notificationMode == 'none',
                      onSelected: _isSubmitting
                          ? null
                          : (_) {
                              _markFormEdited();
                              setState(() => _notificationMode = 'none');
                            },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  onChanged: (_) => _markFormEdited(),
                  decoration: const InputDecoration(
                    labelText: 'Optional Note',
                    hintText: 'Accessories included, condition notes...',
                  ),
                ),
              ],
            ),
          ),

          if (plainTerms.isNotEmpty) ...[
            const SizedBox(height: 12),
            EwCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                title: const Text('Warranty Terms Preview'),
                subtitle: const Text('Sanitized business default terms'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      plainTerms,
                      style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
          EwPrimaryButton(
            label: 'Issue Warrant',
            icon: Icons.verified_user_rounded,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow(BuildContext context, int index) {
    final row = _rows[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Item ${index + 1}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Spacer(),
            if (_rows.length > 1)
              IconButton(
                tooltip: 'Remove item ${index + 1}',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: AppColors.error,
                onPressed: _isSubmitting ? null : () => _removeRow(index),
              ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: row.productNameController,
          textInputAction: TextInputAction.next,
          onChanged: (value) => _onProductNameChanged(index, value),
          decoration: InputDecoration(
            labelText: 'Product Name *',
            hintText: 'e.g. Samsung Galaxy A55',
            errorText: _fieldError('rows.$index.product_name'),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Product name is required.';
            }
            return null;
          },
        ),
        if (_activeProductRowIndex == index &&
            _productSuggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: _productSuggestions
                  .take(4)
                  .map(
                    (s) => ListTile(
                      dense: true,
                      title: Text(s.name),
                      subtitle: s.unitPrice != null
                          ? Text('TZS ${s.unitPrice!.toStringAsFixed(0)}')
                          : null,
                      onTap: () => _selectProductSuggestion(index, s),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextFormField(
          controller: row.serialController,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _markFormEdited(),
          decoration: InputDecoration(
            labelText: 'Serial / IMEI',
            hintText: 'Optional serial or IMEI number',
            errorText: _fieldError('rows.$index.serial_number'),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: row.quantityController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _markFormEdited(),
                decoration: const InputDecoration(
                  labelText: 'Qty',
                ),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < 1) {
                    return 'Min 1';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: row.priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                onChanged: (_) => _markFormEdited(),
                decoration: InputDecoration(
                  labelText: 'Selling Price (TZS)',
                  errorText: _fieldError('rows.$index.unit_price'),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return null;
                  final parsed = double.tryParse(text);
                  if (parsed == null || parsed < 0) {
                    return 'Invalid price';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditableItemRow {
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController serialController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController priceController = TextEditingController();
  int? stockProductId;

  void dispose() {
    productNameController.dispose();
    serialController.dispose();
    quantityController.dispose();
    priceController.dispose();
  }
}
