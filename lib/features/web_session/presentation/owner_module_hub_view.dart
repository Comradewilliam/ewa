import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../credits/presentation/subscription_status_screen.dart';
import '../../customers/presentation/customers_directory_view.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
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

/// Searchable Owner module hub for Operations, Messaging, and Manage tabs,
/// launching authenticated single-use web-session handoffs via Chrome Custom Tabs.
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
    await _handleWebPortalTap(
      module,
      enableExternalBillingLinks: enableExternalBillingLinks,
    );
  }

  Future<void> _handleWebPortalTap(
    WebSessionModuleDescriptor module, {
    required bool enableExternalBillingLinks,
  }) async {
    if (_launchingModuleKey != null) return;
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
    }

    await _launchModule(module);
  }

  Future<void> _launchModule(WebSessionModuleDescriptor module) async {
    setState(() => _launchingModuleKey = module.key);
    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: module.key);
    } on AppException catch (error) {
      if (!mounted) return;
      _showLaunchError(module, error.message);
    } catch (_) {
      if (!mounted) return;
      _showLaunchError(
        module,
        'Unable to open ${module.title} in browser. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _launchingModuleKey = null);
      }
    }
  }

  void _showLaunchError(WebSessionModuleDescriptor module, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _launchModule(module),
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
      _ => Icons.open_in_browser_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enableExternalBillingLinks =
        ref.watch(appConfigProvider).enableExternalBillingLinks;
    final dashboardAsync = ref.watch(dashboardDataProvider);
    final stockLocked = dashboardAsync.maybeWhen(
      data: (data) => data.isStockLocked,
      orElse: () => false,
    );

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
      grouped.putIfAbsent(module.section, () => <WebSessionModuleDescriptor>[])
          .add(module);
    }

    final tabTitle = switch (widget.tab) {
      WebSessionHubTab.operations => 'Operations Hub',
      WebSessionHubTab.messaging => 'Messaging Hub',
      WebSessionHubTab.manage => 'Manage & Settings',
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search $tabTitle modules...',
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
                  message: 'No modules in $tabTitle matched "$_query".',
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
                        (module) {
                          final isNative = _buildNativeScreenForModule(
                                module.key,
                                enableExternalBillingLinks:
                                    enableExternalBillingLinks,
                              ) !=
                              null;
                          final allowExternalPortalButton = isNative &&
                              (!module.isBillingSensitive ||
                                  enableExternalBillingLinks);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _ModuleTile(
                              module: module,
                              isNative: isNative,
                              showExternalBillingBadge:
                                  module.isBillingSensitive &&
                                      enableExternalBillingLinks,
                              isStockLocked:
                                  stockLocked && module.requiresStockAccess,
                              isLaunching: _launchingModuleKey == module.key,
                              onTap: () => _handleModuleTap(
                                module,
                                enableExternalBillingLinks:
                                    enableExternalBillingLinks,
                              ),
                              onOpenWebPortal: allowExternalPortalButton
                                  ? () => _handleWebPortalTap(
                                        module,
                                        enableExternalBillingLinks:
                                            enableExternalBillingLinks,
                                      )
                                  : null,
                            ),
                          );
                        },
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
    required this.isNative,
    required this.showExternalBillingBadge,
    required this.isStockLocked,
    required this.isLaunching,
    required this.onTap,
    this.onOpenWebPortal,
  });

  final WebSessionModuleDescriptor module;
  final bool isNative;
  final bool showExternalBillingBadge;
  final bool isStockLocked;
  final bool isLaunching;
  final VoidCallback onTap;
  final VoidCallback? onOpenWebPortal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EwCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: isLaunching ? null : onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      module.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isNative)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'NATIVE',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    if (isStockLocked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'LOCKED',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.info,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    if (showExternalBillingBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'EXTERNAL BILLING',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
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
          else if (onOpenWebPortal != null) ...[
            IconButton(
              tooltip: 'Open in Web Portal',
              icon: const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppColors.primaryNavy,
              ),
              onPressed: onOpenWebPortal,
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ] else if (isNative)
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textSecondary,
            )
          else
            const Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: AppColors.primaryNavy,
            ),
        ],
      ),
    );
  }
}
