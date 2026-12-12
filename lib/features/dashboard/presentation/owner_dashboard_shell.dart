import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';

/// Basic Business Owner mobile dashboard shell using clearly identified mock data.
///
/// Follows the proposed mobile-first navigation shell (pending prototype approval).
/// Payment UI and full business module integrations are intentionally excluded.
class OwnerDashboardShell extends ConsumerStatefulWidget {
  const OwnerDashboardShell({super.key});

  @override
  ConsumerState<OwnerDashboardShell> createState() =>
      _OwnerDashboardShellState();
}

class _OwnerDashboardShellState extends ConsumerState<OwnerDashboardShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final businessName =
        (authState.context?.business['name'] ?? 'Demo Business (Mock)')
            .toString();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Owner Dashboard'),
            Text(
              businessName,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: _selectedIndex == 0
            ? const _OwnerHomeMockBody()
            : _FoundationSectionPlaceholder(
                title: _tabTitle(_selectedIndex),
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            selectedIcon: Icon(Icons.verified_user_rounded),
            label: 'Warrants',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Operations',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Messaging',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'Manage',
          ),
        ],
      ),
    );
  }

  String _tabTitle(int index) {
    return switch (index) {
      1 => 'Warrants (Foundation Placeholder)',
      2 => 'Operations Hub (Foundation Placeholder)',
      3 => 'Messaging Hub (Foundation Placeholder)',
      4 => 'Manage & Settings (Foundation Placeholder)',
      _ => 'Owner Dashboard',
    };
  }
}

class _OwnerHomeMockBody extends StatelessWidget {
  const _OwnerHomeMockBody();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        EwCard(
          backgroundColor: AppColors.secondaryGoldSoft,
          borderColor: AppColors.secondaryGoldDark,
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.primaryNavyDark,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'MOCK DATA — FOUNDATION PREVIEW. Values below are sample placeholders, not live production records.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavyDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(
              child: EwKpiCard(
                title: 'Warrants (Mock)',
                value: '24',
                subtitle: 'Sample count',
                icon: Icons.verified_outlined,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: EwKpiCard(
                title: 'Active (Mock)',
                value: '18',
                subtitle: 'Sample active',
                icon: Icons.check_circle_outline,
                accentColor: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(
              child: EwKpiCard(
                title: 'SMS Credits (Mock)',
                value: '120',
                subtitle: 'Sample balance',
                icon: Icons.sms_outlined,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: EwKpiCard(
                title: 'Document Credits (Mock)',
                value: '45',
                subtitle: 'Sample balance',
                icon: Icons.description_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        EwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Store Scope (Mock)', style: textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'All Stores (2 mock branches). Multi-store switching and live API integration await staging and schema verification.',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FoundationSectionPlaceholder extends StatelessWidget {
  const _FoundationSectionPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return EwEmptyStateView(
      title: title,
      message:
          'Full business modules, web-session handoff, and payment features are intentionally deferred until Task 005 review and backend confirmations.',
      icon: Icons.layers_outlined,
    );
  }
}
