import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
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

  Future<void> _handleModuleTap(WebSessionModuleDescriptor module) async {
    if (_launchingModuleKey != null) return;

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
                        (module) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ModuleTile(
                            module: module,
                            isStockLocked:
                                stockLocked && module.requiresStockAccess,
                            isLaunching: _launchingModuleKey == module.key,
                            onTap: () => _handleModuleTap(module),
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
    required this.isStockLocked,
    required this.isLaunching,
    required this.onTap,
  });

  final WebSessionModuleDescriptor module;
  final bool isStockLocked;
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
                    if (module.isBillingSensitive)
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
          const SizedBox(width: 10),
          if (isLaunching)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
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
