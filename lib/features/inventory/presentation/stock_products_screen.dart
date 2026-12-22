import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../web_session/presentation/web_session_providers.dart';
import '../domain/inventory_models.dart';
import 'create_stock_receipt_screen.dart';
import 'inventory_controller.dart';

/// Native Stock Catalog screen (`GET /api/v1/stock/products`) with locked-stock
/// banner, Cashier cost redaction, and RBAC-gated `+ Add Stock Receipt`.
class StockProductsScreen extends ConsumerStatefulWidget {
  const StockProductsScreen({super.key});

  @override
  ConsumerState<StockProductsScreen> createState() =>
      _StockProductsScreenState();
}

class _StockProductsScreenState extends ConsumerState<StockProductsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(stockProductsProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(stockProductsProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    ref.read(stockProductsProvider.notifier).search(_searchController.text);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(stockProductsProvider.notifier).search('');
  }

  Future<void> _openStockUnlockPortal() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Open External Web Portal'),
        content: const Text(
          'Unlocking Stock Dashboard opens the eWarrant web portal in your browser. '
          'Billing and module unlocks are managed outside the Play Store app. '
          'Do you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Continue to Web Portal'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: 'stock-dashboard');
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Unable to open web portal. Please try again.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockProductsProvider);
    final authState = ref.watch(authControllerProvider);
    final enableExternalBillingLinks =
        ref.watch(appConfigProvider).enableExternalBillingLinks;
    final isOwner = authState.role == FoundationUserRole.businessOwner;
    final permissions = authState.context?.permissions ?? const <String>[];
    final canAddStock =
        isOwner || permissions.contains('manage_stock_products');
    final stockLocked = ref.watch(dashboardDataProvider).maybeWhen(
          data: (d) => d.isStockLocked,
          orElse: () => false,
        );
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Catalog'),
      ),
      floatingActionButton: canAddStock
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const CreateStockReceiptScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Stock Receipt'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            if (stockLocked)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: EwCard(
                  backgroundColor: AppColors.infoSoft,
                  borderColor: AppColors.info,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.info,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Stock Dashboard is currently locked for this business.',
                          style: textTheme.bodyMedium?.copyWith(fontSize: 12),
                        ),
                      ),
                      if (isOwner && enableExternalBillingLinks)
                        TextButton(
                          onPressed: _openStockUnlockPortal,
                          child: const Text('Unlock'),
                        ),
                    ],
                  ),
                ),
              ),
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
                        hintText: 'Search product, SKU, or barcode...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear stock search',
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
                    tooltip: 'Search stock',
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

  Widget _buildBody(BuildContext context, StockProductsState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(message: 'Loading stock catalog...');
    }

    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Stock Access Restricted',
        message: state.error?.message ??
            'Your account does not currently have permission to view stock products.',
        icon: Icons.lock_outline_rounded,
        retryLabel: 'Retry',
        onRetry: () => ref.read(stockProductsProvider.notifier).refresh(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Stock',
        message: state.error!.message,
        onRetry: () => ref.read(stockProductsProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final hasQuery = state.searchQuery.isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => ref.read(stockProductsProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            EwEmptyStateView(
              title: hasQuery ? 'No Matching Products' : 'No Stock Products',
              message: hasQuery
                  ? 'No stock items matched "${state.searchQuery}".'
                  : 'Approved stock products for this store scope will appear here.',
              icon: Icons.inventory_2_outlined,
              actionLabel: hasQuery ? 'Clear search' : 'Refresh',
              onAction: hasQuery
                  ? _clearSearch
                  : () => ref.read(stockProductsProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(stockProductsProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
        itemCount: state.items.length +
            (state.canLoadMore || state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            return _StockProductCard(product: state.items[index]);
          }
          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EwLoadingIndicator(message: 'Loading more products...'),
            );
          }
          return Center(
            child: EwSecondaryButton(
              label: 'Load more products',
              onPressed: () =>
                  ref.read(stockProductsProvider.notifier).loadNextPage(),
            ),
          );
        },
      ),
    );
  }
}

class _StockProductCard extends StatelessWidget {
  const _StockProductCard({required this.product});

  final StockProductSummary product;

  static String _formatQuantity(double qty) {
    return qty.truncateToDouble() == qty
        ? qty.toInt().toString()
        : qty.toStringAsFixed(1);
  }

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
                  product.name ?? 'Unnamed Product',
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (product.quantity != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: product.quantity! > 0
                        ? AppColors.successSoft
                        : AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Qty: ${_formatQuantity(product.quantity!)}',
                    style: textTheme.labelMedium?.copyWith(
                      color: product.quantity! > 0
                          ? AppColors.success
                          : AppColors.warning,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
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
              if (product.sku != null)
                Text(
                  'SKU: ${product.sku}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              if (product.barcode != null)
                Text(
                  'Barcode: ${product.barcode}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              if (product.category != null)
                Text(
                  product.category!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              if (product.sellingPrice != null)
                Text(
                  'Price: TZS ${product.sellingPrice!.toStringAsFixed(0)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavy,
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
