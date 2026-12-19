import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/invoice_models.dart';
import 'create_invoice_screen.dart';
import 'invoices_controller.dart';

/// Native Invoices, Receipts & Proformas directory (`GET /api/v1/invoices`)
/// with non-logout `403` handling and RBAC-gated `+ Create Invoice`.
class InvoicesDirectoryScreen extends ConsumerStatefulWidget {
  const InvoicesDirectoryScreen({super.key});

  @override
  ConsumerState<InvoicesDirectoryScreen> createState() =>
      _InvoicesDirectoryScreenState();
}

class _InvoicesDirectoryScreenState
    extends ConsumerState<InvoicesDirectoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(invoicesDirectoryProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(invoicesDirectoryProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    ref.read(invoicesDirectoryProvider.notifier).search(_searchController.text);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(invoicesDirectoryProvider.notifier).search('');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(invoicesDirectoryProvider);
    final authState = ref.watch(authControllerProvider);
    final isOwner = authState.role == FoundationUserRole.businessOwner;
    final permissions = authState.context?.permissions ?? const <String>[];
    final canCreateInvoice = isOwner || permissions.contains('create_invoice');

    return Scaffold(
      appBar: AppBar(title: const Text('Invoices & Receipts')),
      floatingActionButton: canCreateInvoice
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const CreateInvoiceScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.note_add_outlined),
              label: const Text('Create Invoice'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _submitSearch(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search customer, phone, or document #...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear invoice search',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: _clearSearch,
                              )
                            : null,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Search invoices',
                    onPressed: state.isLoading ? null : _submitSearch,
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, InvoicesDirectoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(message: 'Loading invoices...');
    }

    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Invoices Access Restricted',
        message: state.error?.message ??
            'Your account does not currently have permission to view invoices.',
        icon: Icons.lock_outline_rounded,
        retryLabel: 'Retry',
        onRetry: () => ref.read(invoicesDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Invoices',
        message: state.error!.message,
        onRetry: () => ref.read(invoicesDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final hasQuery = state.searchQuery.isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => ref.read(invoicesDirectoryProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            EwEmptyStateView(
              title: hasQuery ? 'No Matching Documents' : 'No Invoices Found',
              message: hasQuery
                  ? 'No invoices, receipts, or proformas matched "${state.searchQuery}".'
                  : 'Invoices, receipts, and proformas for this store scope will appear here.',
              icon: Icons.receipt_long_outlined,
              actionLabel: hasQuery ? 'Clear search' : 'Refresh',
              onAction: hasQuery
                  ? _clearSearch
                  : () =>
                      ref.read(invoicesDirectoryProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(invoicesDirectoryProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
        itemCount: state.items.length +
            (state.canLoadMore || state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            return _InvoiceCard(invoice: state.items[index]);
          }
          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EwLoadingIndicator(message: 'Loading more documents...'),
            );
          }
          return Center(
            child: EwSecondaryButton(
              label: 'Load more invoices',
              onPressed: () =>
                  ref.read(invoicesDirectoryProvider.notifier).loadNextPage(),
            ),
          );
        },
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice});

  final InvoiceSummary invoice;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final docType = (invoice.documentType ?? 'invoice').toUpperCase();
    return EwCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice.customerName ?? 'Unnamed Customer',
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  docType,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.info,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (invoice.documentNumber != null)
                Text(
                  '#${invoice.documentNumber}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              if (invoice.totalAmount != null)
                Text(
                  'Total: TZS ${invoice.totalAmount!.toStringAsFixed(0)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              if (invoice.paidAmount != null)
                Text(
                  'Paid: TZS ${invoice.paidAmount!.toStringAsFixed(0)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.success,
                    fontSize: 12,
                  ),
                ),
              if (invoice.balanceAmount != null && invoice.balanceAmount! > 0)
                Text(
                  'Bal: TZS ${invoice.balanceAmount!.toStringAsFixed(0)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.warning,
                    fontSize: 12,
                  ),
                ),
              if (invoice.status != null)
                Text(
                  invoice.status!.toUpperCase(),
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
