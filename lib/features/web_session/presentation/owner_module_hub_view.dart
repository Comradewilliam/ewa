import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/web_session_models.dart';
import 'owner_category_modules_screen.dart';

/// Unified Owner module hub for Operations, Messaging, and Manage tabs.
///
/// - On [WebSessionHubTab.operations] and [WebSessionHubTab.manage]:
///   - When search is empty, displays scannable **Category Cards** that drill
///     down into [OwnerCategoryModulesScreen].
///   - When typing in the search bar, immediately filters and displays matching
///     module rows directly across all categories in that tab.
/// - On [WebSessionHubTab.messaging] (5 modules total), displays the compact
///   direct list immediately on one screen.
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

  bool get _usesCategoryCardsWhenUnfiltered =>
      widget.tab == WebSessionHubTab.operations ||
      widget.tab == WebSessionHubTab.manage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enableExternalBillingLinks =
        ref.watch(appConfigProvider).enableExternalBillingLinks;

    final allForTab = WebSessionCatalog.modulesForTab(widget.tab);
    final normalizedQuery = _query.trim().toLowerCase();
    final isSearching = normalizedQuery.isNotEmpty;

    final filtered = !isSearching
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
              : (_usesCategoryCardsWhenUnfiltered && !isSearching)
                  ? ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: grouped.entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final entry = grouped.entries.elementAt(index);
                        final categoryName = entry.key;
                        final categoryModules = List<WebSessionModuleDescriptor>.unmodifiable(
                          entry.value,
                        );
                        return _OwnerCategoryCard(
                          title: categoryName,
                          subtitle:
                              OwnerCategoryModulesScreen.summaryForCategory(
                                categoryName,
                              ),
                          icon: OwnerCategoryModulesScreen.iconForCategory(
                            categoryName,
                          ),
                          moduleCount: categoryModules.length,
                          onTap: () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => OwnerCategoryModulesScreen(
                                  categoryTitle: categoryName,
                                  modules: categoryModules,
                                ),
                              ),
                            );
                          },
                        );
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
                                  OwnerCategoryModulesScreen.iconForCategory(
                                    entry.key,
                                  ),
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
                              child: OwnerModuleTile(
                                module: module,
                                icon: OwnerCategoryModulesScreen.iconForModule(
                                  module,
                                ),
                                isLaunching: _launchingModuleKey == module.key,
                                onTap: () {
                                  if (_launchingModuleKey != null) return;
                                  OwnerCategoryModulesScreen
                                      .openModuleFromContext(
                                        context: context,
                                        ref: ref,
                                        module: module,
                                        enableExternalBillingLinks:
                                            enableExternalBillingLinks,
                                        setLaunchingKey: (key) => setState(
                                          () => _launchingModuleKey = key,
                                        ),
                                        isMounted: () => mounted,
                                      );
                                },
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

class _OwnerCategoryCard extends StatelessWidget {
  const _OwnerCategoryCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.moduleCount,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final int moduleCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final countLabel = '$moduleCount ${moduleCount == 1 ? 'tool' : 'tools'}';

    return EwCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryNavy.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 22,
              color: AppColors.primaryNavy,
            ),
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
                        title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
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
                        color: AppColors.secondaryGoldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        countLabel,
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
                  subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 22,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
