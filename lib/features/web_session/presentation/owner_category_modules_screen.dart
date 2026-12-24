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

/// Drill-down screen showing only the module rows belonging to a selected
/// Operations or Manage category (e.g. `Inventory & Stock`, `Finance`).
class OwnerCategoryModulesScreen extends ConsumerStatefulWidget {
  const OwnerCategoryModulesScreen({
    super.key,
    required this.categoryTitle,
    required this.modules,
  });

  final String categoryTitle;
  final List<WebSessionModuleDescriptor> modules;

  /// Resolves the native screen for [moduleKey] when natively implemented,
  /// preserving Choice 6A Play Store billing compliance.
  static Widget? buildNativeScreenForModule(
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

  /// Resolves the icon for a category section.
  static IconData iconForCategory(String section) {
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

  /// Resolves a concise merchant-friendly summary subtitle for each category card.
  static String summaryForCategory(String section) {
    return switch (section) {
      'Inventory & Stock' =>
        'Catalog, stock receipts, counts, transfers, and valuation reports',
      'Sales & Invoices' =>
        'Quick sales, pending orders, invoices, purchases, and returns',
      'Customers' => 'Customer directory, profiles, and Google Contacts sync',
      'Warrants' => 'Issue new warranty certificates and manage records',
      'Finance' => 'Consolidated ledger, expenses, and other business income',
      'Administration' => 'Stores, branches, cashiers, and staff permissions',
      'Billing & Plan' => 'Credit balances, ledger history, and plan status',
      'Analytics & Feedback' =>
        'Warranty analytics, customer reviews, and audit logs',
      'Business Settings' =>
        'Business profile, public listing, warranty terms, and periods',
      'Support' => 'Direct conversations with the eWarrant support team',
      _ => 'Manage business operations and tools',
    };
  }

  /// Resolves a dedicated leading icon for [module].
  static IconData iconForModule(WebSessionModuleDescriptor module) {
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
      _ => iconForCategory(module.section),
    };
  }

  /// Shared module navigation dispatcher used by both [OwnerCategoryModulesScreen]
  /// and [OwnerModuleHubView] (direct Messaging list and cross-category search).
  static Future<void> openModuleFromContext({
    required BuildContext context,
    required WidgetRef ref,
    required WebSessionModuleDescriptor module,
    required bool enableExternalBillingLinks,
    required void Function(String? key) setLaunchingKey,
    required bool Function() isMounted,
  }) async {
    final nativeScreen = buildNativeScreenForModule(
      module.key,
      enableExternalBillingLinks: enableExternalBillingLinks,
    );
    if (nativeScreen != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => nativeScreen),
      );
      return;
    }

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
      if (confirmed != true || !isMounted() || !context.mounted) return;
      await _runLaunch(
        context: context,
        module: module,
        setLaunchingKey: setLaunchingKey,
        isMounted: isMounted,
        action: () => ref
            .read(webSessionHandoffServiceProvider)
            .openModule(module: module.key),
      );
      return;
    }

    await _runLaunch(
      context: context,
      module: module,
      setLaunchingKey: setLaunchingKey,
      isMounted: isMounted,
      action: () => ref.read(inAppPortalHandoffServiceProvider).openModule(
            context,
            module: module.key,
            title: module.title,
          ),
    );
  }

  static Future<void> _runLaunch({
    required BuildContext context,
    required WebSessionModuleDescriptor module,
    required void Function(String? key) setLaunchingKey,
    required bool Function() isMounted,
    required Future<void> Function() action,
  }) async {
    setLaunchingKey(module.key);
    try {
      await action();
    } on AppException catch (error) {
      if (!isMounted() || !context.mounted) return;
      _showLaunchError(
        context,
        error.message,
        onRetry: () => _runLaunch(
          context: context,
          module: module,
          setLaunchingKey: setLaunchingKey,
          isMounted: isMounted,
          action: action,
        ),
      );
    } catch (_) {
      if (!isMounted() || !context.mounted) return;
      _showLaunchError(
        context,
        'Unable to open ${module.title} right now. Please try again.',
        onRetry: () => _runLaunch(
          context: context,
          module: module,
          setLaunchingKey: setLaunchingKey,
          isMounted: isMounted,
          action: action,
        ),
      );
    } finally {
      if (isMounted()) {
        setLaunchingKey(null);
      }
    }
  }

  static void _showLaunchError(
    BuildContext context,
    String message, {
    required VoidCallback onRetry,
  }) {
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

  @override
  ConsumerState<OwnerCategoryModulesScreen> createState() =>
      _OwnerCategoryModulesScreenState();
}

class _OwnerCategoryModulesScreenState
    extends ConsumerState<OwnerCategoryModulesScreen> {
  String? _launchingModuleKey;

  @override
  Widget build(BuildContext context) {
    final enableExternalBillingLinks =
        ref.watch(appConfigProvider).enableExternalBillingLinks;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.categoryTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          itemCount: widget.modules.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final module = widget.modules[index];
            return OwnerModuleTile(
              module: module,
              icon: OwnerCategoryModulesScreen.iconForModule(module),
              isLaunching: _launchingModuleKey == module.key,
              onTap: () {
                if (_launchingModuleKey != null) return;
                OwnerCategoryModulesScreen.openModuleFromContext(
                  context: context,
                  ref: ref,
                  module: module,
                  enableExternalBillingLinks: enableExternalBillingLinks,
                  setLaunchingKey: (key) =>
                      setState(() => _launchingModuleKey = key),
                  isMounted: () => mounted,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Unified native module tile (`leading icon + title + subtitle + chevron >`).
class OwnerModuleTile extends StatelessWidget {
  const OwnerModuleTile({
    super.key,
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
