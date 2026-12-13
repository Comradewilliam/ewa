import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/config/core_providers.dart';
import '../../../shared/widgets/ew_loading_indicator.dart';
import 'auth_controller.dart';

/// Branded initial launch screen running local bootstrap checks before routing.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    try {
      await ref.read(connectivityMonitorProvider).initialize();
    } catch (_) {
      // Platform channel may be unavailable in unit tests; continue safely.
    }
    if (!mounted) return;
    await ref.read(authControllerProvider.notifier).initializeSession();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.primaryNavy,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryGold,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'eW',
                    style: textTheme.headlineMedium?.copyWith(
                      color: AppColors.primaryNavyDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'eWarrant',
                  style: textTheme.displaySmall?.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Electronic Warrants Management System',
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const EwLoadingIndicator(centered: false),
                const SizedBox(height: 12),
                Text(
                  '${config.environment.label} · Checking session...',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.secondaryGold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
