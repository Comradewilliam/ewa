import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../authentication/presentation/auth_controller.dart';
import '../../customers/presentation/customers_directory_view.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../qr_scanner/presentation/qr_scanner_screen.dart';
import '../../stores/presentation/store_switcher_sheet.dart';
import '../../warrants/presentation/warrants_directory_view.dart';
import 'cashier_home_view.dart';

/// Cashier dashboard shell scoped to backend `Context` (`stores` and `permissions[]`).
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
    final businessName = authState.context?.businessName ?? 'eWarrant';
    final roleLabel = authState.role?.displayLabel ?? 'Cashier';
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
            Text(
              businessName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '$roleLabel • $branchLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Scan Warrant QR',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const QrScannerScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
          ),
          StoreSwitcherButton(
            authState: authState,
            allowAllStores: false,
          ),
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
          _ => const CustomersDirectoryView(isCashier: true),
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
