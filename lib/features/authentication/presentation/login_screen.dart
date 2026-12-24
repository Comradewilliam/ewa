import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/auth_state.dart';
import 'auth_controller.dart';

/// Production Login screen connected to `POST /api/v1/auth/login` + `GET /api/v1/context`.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  /// Duration before floating authentication error popup auto-dismisses.
  static const Duration errorPopupDuration = Duration(milliseconds: 3500);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _lastShownErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initial = ref.read(authControllerProvider);
      if (initial.status == AuthStatus.error && initial.errorMessage != null) {
        _showAuthErrorPopup(initial);
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _dismissErrorPopup({bool clearControllerError = true}) {
    _lastShownErrorMessage = null;
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }
    if (clearControllerError &&
        ref.read(authControllerProvider).status == AuthStatus.error) {
      ref.read(authControllerProvider.notifier).clearError();
    }
  }

  void _showAuthErrorPopup(AuthState errorState) {
    final message = errorState.errorMessage;
    if (!mounted || message == null || message.trim().isEmpty) return;
    _lastShownErrorMessage = message;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: LoginScreen.errorPopupDuration,
          backgroundColor: AppColors.error,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          action: errorState.canRetryRestore
              ? SnackBarAction(
                  label: 'Retry',
                  textColor: AppColors.secondaryGold,
                  onPressed: () {
                    ref
                        .read(authControllerProvider.notifier)
                        .retrySessionRestore();
                  },
                )
              : null,
        ),
      ).closed.then((_) {
        if (!mounted) return;
        final current = ref.read(authControllerProvider);
        if (current.status == AuthStatus.error &&
            current.errorMessage == message &&
            !current.canRetryRestore) {
          _lastShownErrorMessage = null;
          ref.read(authControllerProvider.notifier).clearError();
        }
      });
  }

  void _onInputEdited(String _) {
    if (_lastShownErrorMessage != null ||
        ref.read(authControllerProvider).status == AuthStatus.error) {
      _dismissErrorPopup();
    }
  }

  Future<void> _onLoginPressed() async {
    _dismissErrorPopup();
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
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.error && next.errorMessage != null) {
        if (previous?.status != AuthStatus.error ||
            previous?.errorMessage != next.errorMessage ||
            _lastShownErrorMessage != next.errorMessage) {
          _showAuthErrorPopup(next);
        }
      } else if (next.status == AuthStatus.loading ||
          next.status == AuthStatus.authenticated) {
        _dismissErrorPopup(clearControllerError: false);
      }
    });

    final authState = ref.watch(authControllerProvider);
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
                  const _BrandHeader(),
                  const SizedBox(height: 20),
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
                            'Enter your registered phone number and password.',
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
                            onChanged: _onInputEdited,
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
                            onChanged: _onInputEdited,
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
                                              'Please reset your password at ewarrant.co.tz or contact your business administrator.',
                                        ),
                                child: const Text('Forgot password?'),
                              ),
                              TextButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => EwDialog.showInfo(
                                          context,
                                          title: 'Create Account',
                                          message:
                                              'New business accounts can register at ewarrant.co.tz before signing in on mobile.',
                                        ),
                                child: const Text('Register'),
                              ),
                            ],
                          ),
                        ],
                      ),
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
  const _BrandHeader();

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
                  'Electronic Warrants Management System',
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
