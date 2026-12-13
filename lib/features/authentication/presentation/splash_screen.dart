import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ew_loading_indicator.dart';
import 'auth_controller.dart';

/// Branded startup splash screen aligned with the Android native splash while
/// session restoration runs cleanly in the background.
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
    final textTheme = Theme.of(context).textTheme;
    final isDarkPlatform =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final backgroundColor =
        isDarkPlatform ? AppColors.primaryNavyDark : AppColors.primaryNavy;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: backgroundColor,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/ewarrant_logo_mark.png',
                    width: 88,
                    height: 88,
                    fit: BoxFit.contain,
                    semanticLabel: 'eWarrant brand emblem',
                  ),
                  const SizedBox(height: 18),
                  Image.asset(
                    'assets/images/ewarrant_wordmark_light.png',
                    height: 52,
                    fit: BoxFit.contain,
                    semanticLabel: 'eWarrant',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Electronic Warrants Management System',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  const EwLoadingIndicator(
                    centered: false,
                    color: AppColors.secondaryGold,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Getting your account ready...',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.secondaryGold,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Please wait while we prepare your workspace.',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
