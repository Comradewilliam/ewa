import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../credits/presentation/subscription_status_screen.dart';
import '../../customers/presentation/customers_directory_view.dart';
import '../../finance/presentation/finance_entries_screen.dart';
import '../../inventory/presentation/create_stock_receipt_screen.dart';
import '../../inventory/presentation/purchases_directory_screen.dart';
import '../../inventory/presentation/stock_products_screen.dart';
import '../../invoices/presentation/create_invoice_screen.dart';
import '../../invoices/presentation/invoices_directory_screen.dart';
import '../../notifications/presentation/sms_campaigns_screen.dart';
import '../../reports/presentation/warrant_reports_screen.dart';
import '../../sales/presentation/returns_directory_screen.dart';
import '../../sales/presentation/sales_directory_screen.dart';
import '../../support/presentation/support_conversations_screen.dart';
import '../../warrants/presentation/create_warrant_screen.dart';
import '../domain/web_session_models.dart';
import 'web_session_providers.dart';

/// Unified Owner module hub for Operations, Messaging, and Manage tabs.
///
/// Opens all 14 native screens directly and opens remaining web-backed modules
/// seamlessly inside [InAppPortalScreen] without leaving the app.
class OwnerModuleHubView extends ConsumerStatefulWidget {
  const OwnerModuleHubView({
    super.key,
    required this.tab,
  });

  final WebSessionHubTab tab;

  @override
  ConsumerState<OwnerModuleHubView> createState() => _OwnerModuleHubViewState();
}

class _OwnerModuleHubViewState extends ConsumerState<OwnerModuleHubView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _launchingModuleKey;

  @override
  void didUpdateWidget(covariant OwnerModuleHubView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) {
      _searchController.clear();
      _query = '';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static Widget? _buildNativeScreenForModule(
    String moduleKey, {
    required bool enableExternalBillingLinks,
  }) {
    return switch (moduleKey) {
      'customers' => const OwnerCustomersScreen(),
      'stock' => const StockProductsScreen(),
      'stock-receipts' => const CreateStockReceiptScreen(),
      'purchases' => const PurchasesDirectoryScreen(),
      'sales' => const SalesDirectoryScreen(),
      'returns' => const ReturnsDirectoryScreen(),
      'invoices' => const InvoicesDirectoryScreen(),
      'create-invoice' => const CreateInvoiceScreen(),
      'create-warrant' => const CreateWarrantScreen(),
      'finance' => const FinanceEntriesScreen(),
      'sms' => const SmsCampaignsScreen(),
      'reports' => const WarrantReportsScreen(),
      'subscriptions' => const SubscriptionStatusScreen(),
      'credits' when !enableExternalBillingLinks =>
        const SubscriptionStatusScreen(),
      'support' => const SupportConversationsScreen(),
      _ => null,
    };
  }

  Future<void> _handleModuleTap(
    WebSessionModuleDescriptor module, {
    required bool enableExternalBillingLinks,
  }) async {
    final nativeScreen = _buildNativeScreenForModule(
      module.key,
      enableExternalBillingLinks: enableExternalBillingLinks,
    );
    if (nativeScreen != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => nativeScreen),
      );
      return;
    }

    if (_launchingModuleKey != null) return;

    // Choice 6A Play Store compliance: billing-sensitive modules default to
    // native read-only SubscriptionStatusScreen unless external billing links
    // are explicitly enabled via compile-time configuration.
    if (module.isBillingSensitive && !enableExternalBillingLinks) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const SubscriptionStatusScreen(),
        ),
      );
      return;
    }

    if (module.isBillingSensitive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Open External Web Portal'),
          content: Text(
            '${module.title} opens the eWarrant web portal in your browser. '
            'Billing and subscription purchases are managed outside the Play Store app. '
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
      await _launchExternalBillingModule(module);
      return;
    }

    await _launchInAppModule(module);
  }

  Future<void> _launchInAppModule(WebSessionModuleDescriptor module) async {
    setState(() => _launchingModuleKey = module.key);
    try {
      await ref.read(inAppPortalHandoffServiceProvider).openModule(
            context,
            module: module.key,
            title: module.title,
          );
    } on AppException catch (error) {
      if (!mounted) return;
      _showLaunchError(
        error.message,
        onRetry: () => _launchInAppModule(module),
      );
    } catch (_) {
      if (!mounted) return;
      _showLaunchError(
        'Unable to open ${module.title} right now. Please try again.',
        onRetry: () => _launchInAppModule(module),
      );
    } finally {
      if (mounted) {
        setState(() => _launchingModuleKey = null);
      }
    }
  }

  Future<void> _launchExternalBillingModule(
    WebSessionModuleDescriptor module,
  ) async {
    setState(() => _launchingModuleKey = module.key);
    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: module.key);
    } on AppException catch (error) {
      if (!mounted) return;
      _showLaunchError(
        error.message,
        onRetry: () => _launchExternalBillingModule(module),
      );
    } catch (_) {
      if (!mounted) return;
      _showLaunchError(
        'Unable to open ${module.title}. Please try again.',
        onRetry: () => _launchExternalBillingModule(module),
      );
    } finally {
      if (mounted) {
        setState(() => _launchingModuleKey = null);
      }
    }
  }

  void _showLaunchError(String message, {required VoidCallback onRetry}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: onRetry,
          ),
        ),
      );
  }

  static IconData _iconForSection(String section) {
    return switch (section) {
      'Inventory & Stock' => Icons.inventory_2_outlined,
      'Sales & Invoices' => Icons.receipt_long_outlined,
      'Customers' => Icons.people_outline_rounded,
      'Warrants' => Icons.verified_user_outlined,
      'Finance' => Icons.account_balance_wallet_outlined,
      'Channels' => Icons.forum_outlined,
      'SMS Configuration' => Icons.sms_outlined,
      'Administration' => Icons.admin_panel_settings_outlined,
      'Billing & Plan' => Icons.credit_card_outlined,
      'Analytics & Feedback' => Icons.insights_outlined,
      'Business Settings' => Icons.tune_rounded,
      'Support' => Icons.support_agent_rounded,
      _ => Icons.apps_rounded,
    };
  }

  static IconData _iconForModule(WebSessionModuleDescriptor module) {
    return switch (module.key) {
      'stock-dashboard' => Icons.analytics_outlined,
      'stock' => Icons.inventory_2_outlined,
      'stock-receipts' => Icons.add_box_outlined,
      'stock-take' => Icons.fact_check_outlined,
      'stock-transfers' => Icons.swap_horiz_rounded,
      'stock-transfer-history' => Icons.history_rounded,
      'stock-reports' => Icons.assessment_outlined,
      'sales' => Icons.point_of_sale_rounded,
      'pending-sales' => Icons.pending_actions_rounded,
      'invoices' => Icons.receipt_long_outlined,
      'create-invoice' => Icons.post_add_rounded,
      'purchases' => Icons.shopping_bag_outlined,
      'pre-purchases' => Icons.playlist_add_check_rounded,
      'returns' => Icons.keyboard_return_rounded,
      'customers' => Icons.people_outline_rounded,
      'google-contacts' => Icons.import_contacts_rounded,
      'create-warrant' => Icons.verified_user_outlined,
      'warrants' => Icons.shield_outlined,
      'expenses' => Icons.money_off_csred_outlined,
      'other-income' => Icons.attach_money_rounded,
      'finance' => Icons.account_balance_wallet_outlined,
      'sms' => Icons.sms_outlined,
      'whatsapp' => Icons.chat_outlined,
      'sms-templates' => Icons.article_outlined,
      'sms-logs' => Icons.mark_chat_read_outlined,
      'sender-id' => Icons.badge_outlined,
      'stores' => Icons.storefront_outlined,
      'cashiers' => Icons.manage_accounts_outlined,
      'credits' => Icons.account_balance_outlined,
      'subscriptions' => Icons.workspace_premium_outlined,
      'reports' => Icons.bar_chart_rounded,
      'reviews' => Icons.star_outline_rounded,
      'activity' => Icons.timeline_rounded,
      'public-profile' => Icons.public_rounded,
      'profile' => Icons.business_outlined,
      'warranty-terms' => Icons.gavel_rounded,
      'warrant-periods' => Icons.schedule_rounded,
      'support' => Icons.support_agent_rounded,
      _ => _iconForSection(module.section),
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enableExternalBillingLinks =
        ref.watch(appConfigProvider).enableExternalBillingLinks;

    final allForTab = WebSessionCatalog.modulesForTab(widget.tab);
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? allForTab
        : allForTab.where((m) {
            return m.title.toLowerCase().contains(normalizedQuery) ||
                m.subtitle.toLowerCase().contains(normalizedQuery) ||
                m.section.toLowerCase().contains(normalizedQuery) ||
                m.key.toLowerCase().contains(normalizedQuery);
          }).toList(growable: false);

    // Group preserving declaration order.
    final grouped = <String, List<WebSessionModuleDescriptor>>{};
    for (final module in filtered) {
      grouped
          .putIfAbsent(module.section, () => <WebSessionModuleDescriptor>[])
          .add(module);
    }

    final tabTitle = switch (widget.tab) {
      WebSessionHubTab.operations => 'Operations',
      WebSessionHubTab.messaging => 'Messaging',
      WebSessionHubTab.manage => 'Manage',
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search $tabTitle...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear module search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? EwEmptyStateView(
                  title: 'No Matching Modules',
                  message: 'No items in $tabTitle matched "$_query".',
                  icon: Icons.search_off_rounded,
                  actionLabel: 'Clear search',
                  onAction: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    for (final entry in grouped.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 8),
                        child: Row(
                          children: [
                            Icon(
                              _iconForSection(entry.key),
                              size: 18,
                              color: AppColors.primaryNavy,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              entry.key,
                              style: textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      ...entry.value.map(
                        (module) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ModuleTile(
                            module: module,
                            icon: _iconForModule(module),
                            isLaunching: _launchingModuleKey == module.key,
                            onTap: () => _handleModuleTap(
                              module,
                              enableExternalBillingLinks:
                                  enableExternalBillingLinks,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.module,
    required this.icon,
    required this.isLaunching,
    required this.onTap,
  });

  final WebSessionModuleDescriptor module;
  final IconData icon;
  final bool isLaunching;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EwCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: isLaunching ? null : onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryNavy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 20,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  module.subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isLaunching)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
        ],
      ),
    );
  }
}
