import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/customer_models.dart';
import 'customers_controller.dart';

/// Searchable, paginated read-only Customers directory (`GET /api/v1/customers`).
///
/// Used directly in `CashierDashboardShell` Tab 3 and as a native screen entry
/// point for Business Owners.
class CustomersDirectoryView extends ConsumerStatefulWidget {
  const CustomersDirectoryView({
    super.key,
    required this.isCashier,
  });

  final bool isCashier;

  @override
  ConsumerState<CustomersDirectoryView> createState() =>
      _CustomersDirectoryViewState();
}

class _CustomersDirectoryViewState
    extends ConsumerState<CustomersDirectoryView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(customersDirectoryProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(customersDirectoryProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    ref
        .read(customersDirectoryProvider.notifier)
        .search(_searchController.text);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(customersDirectoryProvider.notifier).search('');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customersDirectoryProvider);
    final textTheme = Theme.of(context).textTheme;

    return Column(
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
                    hintText: 'Search customer name, phone, or email...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear customer search',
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
                tooltip: 'Search customers',
                onPressed: state.isLoading ? null : _submitSearch,
                icon: const Icon(Icons.search_rounded),
              ),
            ],
          ),
        ),
        if (state.pagination != null && state.items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text(
                  'Showing ${state.items.length} of ${state.pagination!.total} customers',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _buildBody(context, state),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, CustomersDirectoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(
        message: 'Loading customers...',
      );
    }

    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Customers Access Restricted',
        message: state.error?.message ??
            'Your account does not currently have permission to view customers.',
        icon: Icons.lock_outline_rounded,
        retryLabel: 'Retry',
        onRetry: () => ref.read(customersDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Customers',
        message: state.error!.message,
        onRetry: () => ref.read(customersDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final hasQuery = state.searchQuery.isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => ref.read(customersDirectoryProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            EwEmptyStateView(
              title: hasQuery ? 'No Matching Customers' : 'No Customers Found',
              message: hasQuery
                  ? 'No customers matched "${state.searchQuery}". Try another search term.'
                  : 'Customers linked to this store scope will appear here.',
              icon: Icons.people_outline_rounded,
              actionLabel: hasQuery ? 'Clear search' : 'Refresh',
              onAction: hasQuery
                  ? _clearSearch
                  : () =>
                      ref.read(customersDirectoryProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(customersDirectoryProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length +
            (state.canLoadMore || state.isLoadingMore || state.error != null
                ? 1
                : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            return _CustomerCard(customer: state.items[index]);
          }

          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EwLoadingIndicator(
                message: 'Loading more customers...',
              ),
            );
          }

          if (state.error != null) {
            return EwCard(
              backgroundColor: AppColors.errorSoft,
              borderColor: AppColors.error.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: AppColors.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.error!.message,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(customersDirectoryProvider.notifier)
                        .loadNextPage(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: EwSecondaryButton(
                label: 'Load more customers',
                onPressed: () => ref
                    .read(customersDirectoryProvider.notifier)
                    .loadNextPage(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer});

  final CustomerSummary customer;

  static String _formatDate(DateTime? parsed, String? raw) {
    if (parsed != null) {
      final y = parsed.year.toString().padLeft(4, '0');
      final m = parsed.month.toString().padLeft(2, '0');
      final d = parsed.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    if (raw != null && raw.isNotEmpty) return raw;
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayName = customer.name ?? 'Unnamed Customer';
    final initial =
        displayName.isNotEmpty ? displayName.characters.first.toUpperCase() : '?';

    return EwCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: AppColors.surfaceVariant,
            foregroundColor: AppColors.primaryNavy,
            child: Text(
              initial,
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (customer.phone != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        customer.phone!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
                if (customer.email != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.email_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          customer.email!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                if (customer.updatedAt != null ||
                    customer.updatedAtRaw != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Updated: ${_formatDate(customer.updatedAt, customer.updatedAtRaw)}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen native Customers directory route for Business Owners.
class OwnerCustomersScreen extends StatelessWidget {
  const OwnerCustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers Directory'),
      ),
      body: const SafeArea(
        child: CustomersDirectoryView(isCashier: false),
      ),
    );
  }
}
