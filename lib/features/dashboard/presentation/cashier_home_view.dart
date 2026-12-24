import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_models.dart';
import '../../authentication/domain/auth_state.dart';
import 'dashboard_providers.dart';

/// Production Branch Home tab for Cashiers.
///
/// Strictly hides `stock_value` and owner-only financial totals (`total_sales`),
/// and handles `403 Forbidden` responses cleanly without logging the cashier out.
class CashierHomeView extends ConsumerWidget {
  const CashierHomeView({
    super.key,
    required this.authState,
  });

  final AuthState authState;

  static String _resolveDisplayValue(Object? raw, String fallback) {
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static String _resolveBranchScopeLabel(UserContext? ctx) {
    if (ctx == null) return 'Assigned Branch';
    final activeId = ctx.activeStoreId;
    for (final store in ctx.stores) {
      if (store.id == activeId) {
        return store.name;
      }
    }
    if (ctx.stores.isNotEmpty) {
      return ctx.stores.first.name;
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
    final roleLabel = authState.role?.displayLabel ?? 'Cashier';
    final userName = _resolveDisplayValue(
      ctx?.user['name'] ?? ctx?.user['full_name'],
      roleLabel,
    );
    final businessName = ctx?.businessName ?? 'eWarrant';
    final branchScopeLabel = _resolveBranchScopeLabel(ctx);
    final dashboardAsync = ref.watch(dashboardDataProvider);

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Business & Branch Header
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
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              businessName,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryGold,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              roleLabel,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.primaryNavyDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$userName • $branchScopeLabel',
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
          const SizedBox(height: 16),

          Text('Branch Overview', style: textTheme.titleMedium),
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
            data: (dashboard) => Row(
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
                        ? 'Notify owner'
                        : 'Ready for issuance',
                    icon: Icons.description_outlined,
                    accentColor: dashboard.isOutOfDocumentCredits
                        ? AppColors.warning
                        : AppColors.success,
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
