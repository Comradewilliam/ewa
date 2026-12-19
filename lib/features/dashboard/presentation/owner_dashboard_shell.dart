import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../warrants/presentation/warrants_directory_view.dart';
import 'owner_home_view.dart';

/// Business Owner dashboard shell showing authenticated backend `Context`
/// (stores, permissions, business/account info) with deferred module tabs.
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
        (authState.context?.business['name'] ?? 'eWarrant Business').toString();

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
          _ => _DeferredSectionPlaceholder(
              title: _tabTitle(_selectedIndex),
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
      2 => 'Operations Hub (Pending Next Task)',
      3 => 'Messaging Hub (Pending Next Task)',
      4 => 'Manage & Settings (Pending Next Task)',
      _ => 'Owner Dashboard',
    };
  }
}

class _DeferredSectionPlaceholder extends StatelessWidget {
  const _DeferredSectionPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return EwEmptyStateView(
      title: title,
      message:
          'Task 006A covers production authentication, /me, /context, session restoration, and logout. Business feature modules follow in subsequent tasks.',
      icon: Icons.layers_outlined,
    );
  }
}
