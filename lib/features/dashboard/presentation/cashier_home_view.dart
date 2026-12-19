import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_models.dart';
import '../../authentication/domain/auth_state.dart';
import 'authenticated_context_summary.dart';
import 'dashboard_providers.dart';

/// Live read-only Branch Home tab for Cashiers.
///
/// Strictly redacts/hides `stock_value` and owner-only financial totals
/// (`total_sales`), and handles `403 Forbidden` responses cleanly without
/// logging the cashier out.
class CashierHomeView extends ConsumerWidget {
  const CashierHomeView({
    super.key,
    required this.authState,
  });

  final AuthState authState;

  static String _resolveBranchScopeLabel(UserContext? ctx) {
    if (ctx == null) return 'Assigned Branch';
    final activeId = ctx.activeStoreId;
    for (final store in ctx.stores) {
      if (store.id == activeId) {
        return '${store.name} (#${store.id})';
      }
    }
    if (ctx.stores.isNotEmpty) {
      final first = ctx.stores.first;
      return '${first.name} (#${first.id})';
    }
    return 'Assigned Branch';
  }

  static String _errorMessage(Object error) {
    if (error is AppException) return error.message;
    return 'Unable to load branch metrics right now.';
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(dashboardDataProvider);
    await ref
        .read(dashboardDataProvider.future)
        .then((_) {}, onError: (_, _) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final ctx = authState.context;
    final userName =
        (ctx?.user['name'] ?? ctx?.user['full_name'] ?? 'Cashier').toString();
    final branchScopeLabel = _resolveBranchScopeLabel(ctx);
    final dashboardAsync = ref.watch(dashboardDataProvider);

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: AuthenticatedContextSummary(
        authState: authState,
        headerChildren: <Widget>[
          // Compact Branch Header
          EwCard(
            padding: const EdgeInsets.all(14),
            backgroundColor: AppColors.primaryNavy,
            borderColor: AppColors.primaryNavyDark,
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.secondaryGold,
                  foregroundColor: AppColors.primaryNavyDark,
                  child: Icon(Icons.point_of_sale_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Scope: $branchScopeLabel',
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh branch metrics',
                  color: AppColors.secondaryGold,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => _refresh(ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Text('Branch Operational Metrics', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          dashboardAsync.when(
            loading: () => const EwCard(
              child: EwLoadingIndicator(
                message: 'Loading branch metrics...',
              ),
            ),
            error: (error, _) => EwErrorStateView(
              title: error is ForbiddenException
                  ? 'Branch Metrics Restricted'
                  : 'Branch Metrics Unavailable',
              message: _errorMessage(error),
              icon: error is ForbiddenException
                  ? Icons.lock_outline_rounded
                  : Icons.error_outline_rounded,
              retryLabel: 'Retry',
              onRetry: () => ref.invalidate(dashboardDataProvider),
            ),
            data: (dashboard) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: EwKpiCard(
                        title: 'Branch Warrants',
                        value: '${dashboard.warrantCount}',
                        subtitle: 'Store-scoped count',
                        icon: Icons.verified_user_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: EwKpiCard(
                        title: 'Document Credits',
                        value: dashboard.isOutOfDocumentCredits
                            ? '0 (Low)'
                            : 'Available',
                        subtitle: dashboard.isOutOfDocumentCredits
                            ? 'Notify business owner'
                            : 'Ready for issuance',
                        icon: Icons.description_outlined,
                        accentColor: dashboard.isOutOfDocumentCredits
                            ? AppColors.warning
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                EwCard(
                  backgroundColor: AppColors.surfaceVariant,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: AppColors.primaryNavy,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Financial totals and stock valuation are hidden on Cashier accounts.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
