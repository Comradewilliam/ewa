import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../authentication/presentation/auth_controller.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../qr_scanner/presentation/qr_scanner_screen.dart';
import '../../stores/presentation/store_switcher_sheet.dart';
import '../../warrants/presentation/warrants_directory_view.dart';
import '../../web_session/domain/web_session_models.dart';
import '../../web_session/presentation/owner_module_hub_view.dart';
import 'owner_home_view.dart';

/// Owner dashboard shell providing live Home KPIs & Quick Actions,
/// Warrants directory, and unified Operations, Messaging, and Manage tabs.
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
    final businessName = authState.context?.businessName ?? 'eWarrant';
    final roleLabel = authState.role?.displayLabel ?? 'Owner';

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
              roleLabel,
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
            allowAllStores: true,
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
          0 => OwnerHomeView(authState: authState),
          1 => const WarrantsDirectoryView(isCashier: false),
          2 => const OwnerModuleHubView(tab: WebSessionHubTab.operations),
          3 => const OwnerModuleHubView(tab: WebSessionHubTab.messaging),
          _ => const OwnerModuleHubView(tab: WebSessionHubTab.manage),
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
}
