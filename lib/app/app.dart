import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/connectivity_monitor.dart';
import '../core/config/core_providers.dart';
import '../shared/widgets/ew_connectivity_banner.dart';
import '../core/routing/app_router.dart';
import '../core/theme/app_theme.dart';

/// Root widget configuring Material 3 theme, GoRouter, and global connectivity banner.
class EwarrantApp extends ConsumerWidget {
  const EwarrantApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final networkAsync = ref.watch(networkStatusStreamProvider);
    final snapshot = networkAsync.value ?? const NetworkStatusSnapshot.initial();

    return MaterialApp.router(
      title: 'eWarrant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) {
        return Column(
          children: [
            EwConnectivityBanner(snapshot: snapshot),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
