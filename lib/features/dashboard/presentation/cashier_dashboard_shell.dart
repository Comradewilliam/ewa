import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../warrants/presentation/warrants_directory_view.dart';
import 'cashier_home_view.dart';

/// Cashier / Employee dashboard shell scoped to backend `Context` (`stores` and
/// `permissions[]`) while keeping restricted modules disabled.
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
    final activeId = authState.context?.activeStoreId;
    var branchLabel = 'Assigned Branch';
    for (final store in stores) {
      if (store.id == activeId) {
        branchLabel = store.name;
        break;
      }
    }
    if (branchLabel == 'Assigned Branch' && stores.isNotEmpty) {
      branchLabel = stores.first.name;
    }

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
            onPressed: authState.isLoading
                ? null
                : () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (_selectedIndex) {
          0 => CashierHomeView(authState: authState),
          1 => const WarrantsDirectoryView(isCashier: true),
          _ => const EwEmptyStateView(
              title: 'Branch Customers (Pending Next Task)',
              message:
                  'Role-scoped business modules are enforced by backend permissions and follow in subsequent milestones.',
              icon: Icons.lock_outline_rounded,
            ),
        },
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
