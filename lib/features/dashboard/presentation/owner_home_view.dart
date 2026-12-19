import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_models.dart';
import '../../authentication/domain/auth_state.dart';
import '../../credits/domain/credit_models.dart';
import '../../credits/presentation/credits_providers.dart';
import '../../customers/presentation/customers_directory_view.dart';
import '../domain/dashboard_models.dart';
import 'authenticated_context_summary.dart';
import 'dashboard_providers.dart';

/// Live read-only Home tab for Business Owners displaying store-scoped
/// Dashboard KPIs (`GET /dashboard`), Credit Balances (`GET /credits/balances`),
/// Out-of-Credits warning banner, Stock Dashboard unlock notice, and compact
/// account/store context.
class OwnerHomeView extends ConsumerWidget {
  const OwnerHomeView({
    super.key,
    required this.authState,
  });

  final AuthState authState;

  static String _resolveActiveStoreLabel(UserContext? ctx) {
    if (ctx == null) return 'All Stores';
    final activeId = ctx.activeStoreId;
    if (activeId == null) {
      return ctx.stores.isEmpty ? 'Default Business Scope' : 'All Allowed Stores';
    }
    for (final store in ctx.stores) {
      if (store.id == activeId) {
        return '${store.name} (#${store.id})';
      }
    }
    return 'Store #$activeId';
  }

  static String _formatCurrency(double amount) {
    final rounded = amount.truncateToDouble() == amount
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    final parts = rounded.split('.');
    final intPart = parts[0];
    final isNegative = intPart.startsWith('-');
    final digits = isNegative ? intPart.substring(1) : intPart;
    final buffer = StringBuffer();
    if (isNegative) buffer.write('-');
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    if (parts.length > 1) {
      buffer
        ..write('.')
        ..write(parts[1]);
    }
    return 'TZS $buffer';
  }

  static String _formatNumber(double value) {
    if (value.truncateToDouble() == value) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  static String _errorMessage(Object error) {
    if (error is AppException) return error.message;
    return 'Unable to load live metrics right now.';
  }

  Future<void> _refreshAll(WidgetRef ref) async {
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(creditBalancesProvider);
    await Future.wait<void>(<Future<void>>[
      ref.read(dashboardDataProvider.future).then((_) {}, onError: (_, _) {}),
      ref.read(creditBalancesProvider.future).then((_) {}, onError: (_, _) {}),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final ctx = authState.context;
    final userName =
        (ctx?.user['name'] ?? ctx?.user['full_name'] ?? 'Business Owner')
            .toString();
    final businessName =
        (ctx?.business['name'] ?? 'eWarrant Business').toString();
    final storeScopeLabel = _resolveActiveStoreLabel(ctx);

    final dashboardAsync = ref.watch(dashboardDataProvider);
    final creditsAsync = ref.watch(creditBalancesProvider);

    return RefreshIndicator(
      onRefresh: () => _refreshAll(ref),
      child: AuthenticatedContextSummary(
        authState: authState,
        headerChildren: <Widget>[
          // Compact Account & Store Header
          EwCard(
            padding: const EdgeInsets.all(14),
            backgroundColor: AppColors.primaryNavy,
            borderColor: AppColors.primaryNavyDark,
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.secondaryGold,
                  foregroundColor: AppColors.primaryNavyDark,
                  child: Icon(Icons.storefront_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        businessName,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$userName • $storeScopeLabel',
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
                  tooltip: 'Refresh dashboard',
                  color: AppColors.secondaryGold,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => _refreshAll(ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Live Dashboard Section
          Text('Live Business Overview', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          dashboardAsync.when(
            loading: () => const EwCard(
              child: EwLoadingIndicator(
                message: 'Loading live dashboard metrics...',
              ),
            ),
            error: (error, _) => _InlineSectionErrorCard(
              title: error is ForbiddenException
                  ? 'Dashboard Access Restricted'
                  : 'Dashboard Unavailable',
              message: _errorMessage(error),
              icon: error is ForbiddenException
                  ? Icons.lock_outline_rounded
                  : Icons.error_outline_rounded,
              onRetry: () => ref.invalidate(dashboardDataProvider),
            ),
            data: (dashboard) => _OwnerDashboardMetricsSection(
              dashboard: dashboard,
              formatCurrency: _formatCurrency,
            ),
          ),
          const SizedBox(height: 16),

          // Live Credit Balances Section
          Text('Credit Balances', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          creditsAsync.when(
            loading: () => const EwCard(
              child: EwLoadingIndicator(
                message: 'Loading credit balances...',
              ),
            ),
            error: (error, _) => _InlineSectionErrorCard(
              title: error is ForbiddenException
                  ? 'Credits Access Restricted'
                  : 'Credit Balances Unavailable',
              message: _errorMessage(error),
              icon: error is ForbiddenException
                  ? Icons.lock_outline_rounded
                  : Icons.error_outline_rounded,
              onRetry: () => ref.invalidate(creditBalancesProvider),
            ),
            data: (credits) => _CreditBalancesSection(
              credits: credits,
              formatNumber: _formatNumber,
            ),
          ),
          const SizedBox(height: 16),

          // Quick Native Customers Directory Entry for Owners
          EwCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OwnerCustomersScreen(),
                ),
              );
            },
            child: Row(
              children: [
                const Icon(
                  Icons.people_outline_rounded,
                  color: AppColors.primaryNavy,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customers Directory',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Browse and search customers natively',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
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

class _OwnerDashboardMetricsSection extends StatelessWidget {
  const _OwnerDashboardMetricsSection({
    required this.dashboard,
    required this.formatCurrency,
  });

  final DashboardData dashboard;
  final String Function(double) formatCurrency;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dashboard.isOutOfDocumentCredits) ...[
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
                        'Out of Document Credits',
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Your warrant/document credit balance is 0. Top up credits before issuing new warranties.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (dashboard.isStockLocked) ...[
          EwCard(
            backgroundColor: AppColors.infoSoft,
            borderColor: AppColors.info,
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.info,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Stock Dashboard Locked',
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.info,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dashboard.stockAccessModel != null
                            ? 'Unlock Stock Dashboard (${dashboard.stockAccessModel}) to manage inventory, stock receipts, and transfers.'
                            : 'Unlock Stock Dashboard to manage inventory, stock receipts, and transfers.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: EwKpiCard(
                title: 'Warrants',
                value: '${dashboard.warrantCount}',
                subtitle: 'Active store scope',
                icon: Icons.verified_user_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: EwKpiCard(
                title: 'Total Sales',
                value: formatCurrency(dashboard.totalSales),
                subtitle: 'Store-scoped revenue',
                icon: Icons.payments_outlined,
                accentColor: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: EwKpiCard(
                title: 'Stock Value',
                value: formatCurrency(dashboard.stockValue),
                subtitle: dashboard.stockDashboardAccess
                    ? 'Stock module unlocked'
                    : 'Stock module locked',
                icon: Icons.inventory_outlined,
                accentColor: AppColors.info,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: EwKpiCard(
                title: 'Account Plan',
                value: dashboard.trialActive
                    ? 'Trial'
                    : (dashboard.stockSubscriptionActive
                        ? 'Stock Active'
                        : 'Standard'),
                subtitle: dashboard.stockDashboardAccess
                    ? 'Full inventory access'
                    : 'Core warrants access',
                icon: Icons.workspace_premium_outlined,
                accentColor: AppColors.primaryNavyDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CreditBalancesSection extends StatelessWidget {
  const _CreditBalancesSection({
    required this.credits,
    required this.formatNumber,
  });

  final CreditBalancesData credits;
  final String Function(double) formatNumber;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: EwKpiCard(
            title: 'Warrant',
            value: formatNumber(credits.warrant),
            subtitle: 'Credits',
            icon: Icons.description_outlined,
            accentColor:
                credits.isOutOfWarrantCredits ? AppColors.warning : AppColors.primaryNavy,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: EwKpiCard(
            title: 'SMS',
            value: formatNumber(credits.sms),
            subtitle: 'Credits',
            icon: Icons.sms_outlined,
            accentColor: AppColors.info,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: EwKpiCard(
            title: 'WhatsApp',
            value: formatNumber(credits.whatsapp),
            subtitle: 'Credits',
            icon: Icons.chat_outlined,
            accentColor: AppColors.success,
          ),
        ),
      ],
    );
  }
}

class _InlineSectionErrorCard extends StatelessWidget {
  const _InlineSectionErrorCard({
    required this.title,
    required this.message,
    required this.icon,
    required this.onRetry,
  });

  final String title;
  final String message;
  final IconData icon;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EwCard(
      padding: const EdgeInsets.all(12),
      backgroundColor: AppColors.errorSoft,
      borderColor: AppColors.error.withValues(alpha: 0.3),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(color: AppColors.error),
                ),
                Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
