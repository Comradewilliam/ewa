import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/config/core_providers.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/auth_state.dart';
import 'auth_controller.dart';

/// Login UI modeled on the eWarrant website while keeping live auth disabled
/// in the Task 005 foundation phase.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    await ref.read(authControllerProvider.notifier).submitLoginAttempt(
          phone: _phoneController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final config = ref.watch(appConfigProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  _BrandHeader(environmentLabel: config.environment.label),
                  const SizedBox(height: 20),
                  if (authState.status == AuthStatus.error &&
                      authState.errorMessage != null) ...[
                    EwErrorStateView(
                      title: 'Authentication Notice',
                      message: authState.errorMessage!,
                      retryLabel: authState.canRetryRestore
                          ? 'Retry Session Check'
                          : 'Dismiss',
                      onRetry: () {
                        final controller =
                            ref.read(authControllerProvider.notifier);
                        if (authState.canRetryRestore) {
                          controller.retrySessionRestore();
                        } else {
                          controller.clearError();
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  EwCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Sign in to your account',
                            style: textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Use your Business Owner or Cashier credentials.',
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          EwTextField(
                            label: 'Phone Number',
                            controller: _phoneController,
                            hintText: 'e.g. 2557XXXXXXXX or 07XXXXXXXX',
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            prefixIcon: Icons.phone_outlined,
                            enabled: !authState.isLoading,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Phone number is required.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          EwTextField(
                            label: 'Password',
                            controller: _passwordController,
                            hintText: 'Enter password',
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            prefixIcon: Icons.lock_outline_rounded,
                            enabled: !authState.isLoading,
                            onFieldSubmitted: (_) => _onLoginPressed(),
                            validator: (value) {
                              if (value == null || value.length < 6) {
                                return 'Password must be at least 6 characters.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          EwPrimaryButton(
                            label: 'Login',
                            isLoading: authState.isLoading,
                            onPressed: _onLoginPressed,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => EwDialog.showInfo(
                                          context,
                                          title: 'Forgot Password',
                                          message:
                                              'Password recovery is not documented in /api/v1 yet and awaits backend contract confirmation.',
                                        ),
                                child: const Text('Forgot password?'),
                              ),
                              TextButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => EwDialog.showInfo(
                                          context,
                                          title: 'Business Owner Registration',
                                          message:
                                              'Owner registration is not included in /api/v1 yet and awaits backend/web-link confirmation.',
                                        ),
                                child: const Text('Register'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  EwCard(
                    backgroundColor: AppColors.secondaryGoldSoft,
                    borderColor: AppColors.secondaryGoldDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.science_outlined,
                              color: AppColors.primaryNavyDark,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Foundation Preview (Mock Shell Only)',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.primaryNavyDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Live API calls are disabled. Preview role shells with clearly labelled mock data:',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        EwPrimaryButton(
                          label: 'Preview Business Owner Shell',
                          useSecondaryAccent: true,
                          icon: Icons.storefront_outlined,
                          onPressed: authState.isLoading
                              ? null
                              : () => ref
                                  .read(authControllerProvider.notifier)
                                  .enterMockShell(
                                    FoundationUserRole.businessOwner,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        EwSecondaryButton(
                          label: 'Preview Cashier Shell',
                          icon: Icons.badge_outlined,
                          onPressed: authState.isLoading
                              ? null
                              : () => ref
                                  .read(authControllerProvider.notifier)
                                  .enterMockShell(FoundationUserRole.cashier),
                        ),
                      ],
                    ),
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

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.environmentLabel});

  final String environmentLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryNavy,
        borderRadius: BorderRadius.circular(16),
        border: const Border(
          bottom: BorderSide(color: AppColors.secondaryGold, width: 4),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.secondaryGold,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              'eW',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.primaryNavyDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'eWarrant',
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Electronic Warrants Management System · $environmentLabel',
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
