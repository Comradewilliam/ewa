import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';

/// Basic Cashier dashboard shell using clearly identified mock branch data.
///
/// Payment UI and full business module integrations are intentionally excluded.
class CashierDashboardShell extends ConsumerStatefulWidget {
  const CashierDashboardShell({super.key});

  @override
  ConsumerState<CashierDashboardShell> createState() =>
      _CashierDashboardShellState();
}

class _CashierDashboardShellState extends ConsumerState<CashierDashboardShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final stores = authState.context?.stores ?? const [];
    final branchLabel =
        stores.isNotEmpty ? stores.first.name : 'Assigned Branch (Mock)';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cashier Dashboard'),
            Text(
              branchLabel,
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
            ? _CashierHomeMockBody(branchLabel: branchLabel)
            : EwEmptyStateView(
                title: _selectedIndex == 1
                    ? 'Branch Warrants (Foundation Placeholder)'
                    : 'Branch Customers (Foundation Placeholder)',
                message:
                    'Role-scoped business modules await official Context.permissions[] schema confirmation and staging testing.',
                icon: Icons.lock_outline_rounded,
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
            label: 'Branch Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            selectedIcon: Icon(Icons.verified_user_rounded),
            label: 'Warrants',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Customers',
          ),
        ],
      ),
    );
  }
}

class _CashierHomeMockBody extends StatelessWidget {
  const _CashierHomeMockBody({required this.branchLabel});

  final String branchLabel;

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
                  'MOCK DATA — FOUNDATION PREVIEW. Cashier branch metrics below are sample placeholders, not live backend data.',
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
        EwCard(
          child: Row(
            children: [
              const Icon(Icons.store_outlined, color: AppColors.primaryNavy),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Assigned Branch (Mock)', style: textTheme.labelMedium),
                    const SizedBox(height: 2),
                    Text(branchLabel, style: textTheme.titleMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(
              child: EwKpiCard(
                title: 'Branch Warrants (Mock)',
                value: '7',
                subtitle: 'Today sample',
                icon: Icons.verified_outlined,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: EwKpiCard(
                title: 'Branch Sales (Mock)',
                value: '5',
                subtitle: 'Today sample',
                icon: Icons.point_of_sale_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
