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
import '../../invoices/presentation/create_invoice_screen.dart';
import '../../sales/presentation/create_sale_screen.dart';
import '../../warrants/presentation/create_warrant_screen.dart';
import '../domain/dashboard_models.dart';
import 'dashboard_providers.dart';

/// Production Home tab for Owners displaying real business identity,
/// 1-tap Merchant Quick Actions, store-scoped Dashboard KPIs (`GET /dashboard`),
/// and Credit Balances (`GET /credits/balances`).
class OwnerHomeView extends ConsumerStatefulWidget {
  const OwnerHomeView({
    super.key,
    required this.authState,
  });

  final AuthState authState;

  /// Duration before the non-blocking Out-of-Document-Credits popup dismisses.
  static const Duration outOfCreditsPopupDuration = Duration(seconds: 4);

  @override
  ConsumerState<OwnerHomeView> createState() => _OwnerHomeViewState();
}

class _OwnerHomeViewState extends ConsumerState<OwnerHomeView> {
  static String _resolveDisplayValue(Object? raw, String fallback) {
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static String _resolveActiveStoreLabel(UserContext? ctx) {
    if (ctx == null) return 'All Stores';
    final activeId = ctx.activeStoreId;
    if (activeId == null) {
      if (ctx.stores.length == 1) return ctx.stores.first.name;
      return 'All Stores';
    }
    for (final store in ctx.stores) {
      if (store.id == activeId) {
        return store.name;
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

  void _maybeShowOutOfCreditsPopup(DashboardData dashboard) {
    if (!dashboard.isOutOfDocumentCredits) return;
    final alreadyShown = ref.read(outOfCreditsNoticeShownProvider);
    if (alreadyShown) return;

    ref.read(outOfCreditsNoticeShownProvider.notifier).markShown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: OwnerHomeView.outOfCreditsPopupDuration,
            backgroundColor: AppColors.primaryNavyDark,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.secondaryGold,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Warrant document credits are at 0. Top up credits before issuing new warranties.',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    });
  }

  Future<void> _refreshAll() async {
    ref.read(outOfCreditsNoticeShownProvider.notifier).resetForRefresh();
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(creditBalancesProvider);
    await Future.wait<void>(<Future<void>>[
      ref.read(dashboardDataProvider.future).then((_) {}, onError: (_, _) {}),
      ref.read(creditBalancesProvider.future).then((_) {}, onError: (_, _) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<DashboardData>>(dashboardDataProvider, (_, next) {
      next.whenData(_maybeShowOutOfCreditsPopup);
    });

    final textTheme = Theme.of(context).textTheme;
    final ctx = widget.authState.context;
    final roleLabel = widget.authState.role?.displayLabel ?? 'Owner';
    final userName = _resolveDisplayValue(
      ctx?.user['name'] ?? ctx?.user['full_name'],
      roleLabel,
    );
    final businessName = ctx?.businessName ?? 'eWarrant';
    final storeScopeLabel = _resolveActiveStoreLabel(ctx);

    final dashboardAsync = ref.watch(dashboardDataProvider);
    final creditsAsync = ref.watch(creditBalancesProvider);

    dashboardAsync.whenData(_maybeShowOutOfCreditsPopup);

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Business & Account Header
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
                  onPressed: _refreshAll,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Merchant 2x2 Quick Actions Grid
          Text('Quick Actions', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          _OwnerQuickActionsGrid(
            onIssueWarrant: () {
              Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const CreateWarrantScreen(),
                ),
              );
            },
            onQuickSale: () {
              Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const CreateSaleScreen(),
                ),
              );
            },
            onCreateInvoice: () {
              Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const CreateInvoiceScreen(),
                ),
              );
            },
            onCustomers: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const OwnerCustomersScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Live Business Overview Section
          Text('Business Overview', style: textTheme.titleMedium),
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
        ],
      ),
    );
  }
}

class _OwnerQuickActionsGrid extends StatelessWidget {
  const _OwnerQuickActionsGrid({
    required this.onIssueWarrant,
    required this.onQuickSale,
    required this.onCreateInvoice,
    required this.onCustomers,
  });

  final VoidCallback onIssueWarrant;
  final VoidCallback onQuickSale;
  final VoidCallback onCreateInvoice;
  final VoidCallback onCustomers;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                label: 'Issue Warrant',
                subtitle: 'New certificate',
                icon: Icons.verified_user_rounded,
                accentColor: AppColors.primaryNavy,
                onTap: onIssueWarrant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionCard(
                label: 'Quick Sale',
                subtitle: 'Record sale',
                icon: Icons.point_of_sale_rounded,
                accentColor: AppColors.success,
                onTap: onQuickSale,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                label: 'Create Invoice',
                subtitle: 'Invoice or receipt',
                icon: Icons.receipt_long_rounded,
                accentColor: AppColors.info,
                onTap: onCreateInvoice,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionCard(
                label: 'Customers',
                subtitle: 'Directory & history',
                icon: Icons.people_alt_rounded,
                accentColor: AppColors.primaryNavyDark,
                onTap: onCustomers,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EwCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                    ? 'Available'
                    : 'Not activated',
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
            accentColor: credits.isOutOfWarrantCredits
                ? AppColors.warning
                : AppColors.primaryNavy,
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
