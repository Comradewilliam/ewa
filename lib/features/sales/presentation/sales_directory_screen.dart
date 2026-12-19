import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/sales_models.dart';
import 'create_sale_screen.dart';
import 'sales_controller.dart';

/// Native Sales directory screen (`GET /api/v1/sales`) with Cashier profit
/// redaction, non-logout `403` handling, and RBAC-gated `+ Quick Sale`.
class SalesDirectoryScreen extends ConsumerStatefulWidget {
  const SalesDirectoryScreen({super.key});

  @override
  ConsumerState<SalesDirectoryScreen> createState() =>
      _SalesDirectoryScreenState();
}

class _SalesDirectoryScreenState extends ConsumerState<SalesDirectoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(salesDirectoryProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(salesDirectoryProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    ref.read(salesDirectoryProvider.notifier).search(_searchController.text);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(salesDirectoryProvider.notifier).search('');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(salesDirectoryProvider);
    final authState = ref.watch(authControllerProvider);
    final isOwner = authState.role == FoundationUserRole.businessOwner;
    final permissions = authState.context?.permissions ?? const <String>[];
    final canCreateSale = isOwner || permissions.contains('create_sales');

    return Scaffold(
      appBar: AppBar(title: const Text('Sales & Quick Sale')),
      floatingActionButton: canCreateSale
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const CreateSaleScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: const Text('Quick Sale'),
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
                        hintText: 'Search customer, phone, or reference...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear sales search',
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
                    tooltip: 'Search sales',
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

  Widget _buildBody(BuildContext context, SalesDirectoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(message: 'Loading sales...');
    }

    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Sales Access Restricted',
        message: state.error?.message ??
            'Your account does not currently have permission to view sales.',
        icon: Icons.lock_outline_rounded,
        retryLabel: 'Retry',
        onRetry: () => ref.read(salesDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Sales',
        message: state.error!.message,
        onRetry: () => ref.read(salesDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final hasQuery = state.searchQuery.isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => ref.read(salesDirectoryProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            EwEmptyStateView(
              title: hasQuery ? 'No Matching Sales' : 'No Sales Recorded',
              message: hasQuery
                  ? 'No sales matched "${state.searchQuery}".'
                  : 'Stock-backed sales for this store scope will appear here.',
              icon: Icons.point_of_sale_outlined,
              actionLabel: hasQuery ? 'Clear search' : 'Refresh',
              onAction: hasQuery
                  ? _clearSearch
                  : () => ref.read(salesDirectoryProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(salesDirectoryProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
        itemCount: state.items.length +
            (state.canLoadMore || state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            return _SaleCard(sale: state.items[index]);
          }
          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EwLoadingIndicator(message: 'Loading more sales...'),
            );
          }
          return Center(
            child: EwSecondaryButton(
              label: 'Load more sales',
              onPressed: () =>
                  ref.read(salesDirectoryProvider.notifier).loadNextPage(),
            ),
          );
        },
      ),
    );
  }
}

class _SaleCard extends StatelessWidget {
  const _SaleCard({required this.sale});

  final SaleSummary sale;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EwCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  sale.customerName ?? 'Walk-in Customer',
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (sale.totalAmount != null)
                Text(
                  'TZS ${sale.totalAmount!.toStringAsFixed(0)}',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (sale.reference != null)
                Text(
                  'Ref: ${sale.reference}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              if (sale.paymentMode != null)
                Text(
                  'Payment: ${sale.paymentMode!.toUpperCase()}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              if (sale.status != null)
                Text(
                  sale.status!.toUpperCase(),
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.info,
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
