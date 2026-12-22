import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../web_session/presentation/web_session_providers.dart';
import '../domain/subscription_models.dart';
import 'credits_providers.dart';

final subscriptionStatusProvider =
    FutureProvider.autoDispose<SubscriptionStatusData>((ref) async {
  final scope = ref.watch(
    authControllerProvider.select(
      (state) => (
        isAuthenticated: state.isAuthenticated,
        activeStoreId: state.context?.activeStoreId,
        userId: state.context?.user['id'],
        businessId: state.context?.business['id'],
      ),
    ),
  );
  if (!scope.isAuthenticated) {
    throw const UnauthorizedException(
      message: 'Authentication is required to view subscription status.',
      code: 'session_not_ready',
    );
  }
  return ref.watch(creditsRepositoryProvider).fetchSubscriptionStatus();
});

/// Native Subscription & Credit Packages status screen
/// (`GET /api/v1/subscriptions/status` + `GET /api/v1/credits/balances`).
class SubscriptionStatusScreen extends ConsumerWidget {
  const SubscriptionStatusScreen({super.key});

  Future<void> _openBillingPortal(
    BuildContext context,
    WidgetRef ref, {
    required String module,
    required String label,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Open External Web Portal'),
        content: Text(
          '$label opens the eWarrant web portal in your browser. '
          'Billing and subscription purchases are managed outside the Play Store app. '
          'Do you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Continue to Web Portal'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: module);
    } on AppException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Unable to open web portal. Please retry.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(subscriptionStatusProvider);
    final creditsAsync = ref.watch(creditBalancesProvider);
    final isOwner = ref.watch(authControllerProvider).role ==
        FoundationUserRole.businessOwner;
    final enableExternalBillingLinks =
        ref.watch(appConfigProvider).enableExternalBillingLinks;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Subscriptions & Credits')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(subscriptionStatusProvider);
            ref.invalidate(creditBalancesProvider);
            await Future.wait<void>(<Future<void>>[
              ref
                  .read(subscriptionStatusProvider.future)
                  .then((_) {}, onError: (_, _) {}),
              ref
                  .read(creditBalancesProvider.future)
                  .then((_) {}, onError: (_, _) {}),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              statusAsync.when(
                loading: () => const EwCard(
                  child: EwLoadingIndicator(
                    message: 'Loading subscription status...',
                  ),
                ),
                error: (error, _) => EwErrorStateView(
                  title: error is ForbiddenException
                      ? 'Subscription Access Restricted'
                      : 'Unable to Load Subscription',
                  message: error is AppException
                      ? error.message
                      : 'Unable to load subscription status right now.',
                  icon: error is ForbiddenException
                      ? Icons.lock_outline_rounded
                      : Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(subscriptionStatusProvider),
                ),
                data: (sub) => EwCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Subscription Plan',
                              style: textTheme.titleMedium),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: sub.active
                                  ? AppColors.successSoft
                                  : AppColors.warningSoft,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              sub.active ? 'ACTIVE' : 'INACTIVE',
                              style: textTheme.labelMedium?.copyWith(
                                color: sub.active
                                    ? AppColors.success
                                    : AppColors.warning,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        sub.endsAt != null
                            ? 'Valid until: ${sub.endsAt}'
                            : 'No active subscription expiry date.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('Enabled Features', style: textTheme.labelLarge),
                      const SizedBox(height: 6),
                      if (sub.features.isEmpty)
                        Text(
                          'No premium add-on features currently active.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: sub.features
                              .map(
                                (f) => Chip(
                                  label: Text(f),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(growable: false),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              creditsAsync.when(
                loading: () => const EwCard(
                  child: EwLoadingIndicator(
                    message: 'Loading credit balances...',
                  ),
                ),
                error: (error, _) => EwCard(
                  backgroundColor: AppColors.errorSoft,
                  child: Text(
                    error is AppException
                        ? error.message
                        : 'Unable to load credit balances.',
                  ),
                ),
                data: (credits) => Row(
                  children: [
                    Expanded(
                      child: EwKpiCard(
                        title: 'Warrant',
                        value: credits.warrant.toStringAsFixed(0),
                        subtitle: 'Credits',
                        icon: Icons.description_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EwKpiCard(
                        title: 'SMS',
                        value: credits.sms.toStringAsFixed(0),
                        subtitle: 'Credits',
                        icon: Icons.sms_outlined,
                        accentColor: AppColors.info,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EwKpiCard(
                        title: 'WhatsApp',
                        value: credits.whatsapp.toStringAsFixed(0),
                        subtitle: 'Credits',
                        icon: Icons.chat_outlined,
                        accentColor: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              if (isOwner) ...[
                const SizedBox(height: 16),
                if (enableExternalBillingLinks)
                  EwCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Manage Packages & Credits',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'External web portal options (managed outside Google Play Billing).',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        EwSecondaryButton(
                          label: 'Manage Subscriptions in Web Portal',
                          onPressed: () => _openBillingPortal(
                            context,
                            ref,
                            module: 'subscriptions',
                            label: 'Credit Packages',
                          ),
                        ),
                        const SizedBox(height: 8),
                        EwSecondaryButton(
                          label: 'Open Credits History in Web Portal',
                          onPressed: () => _openBillingPortal(
                            context,
                            ref,
                            module: 'credits',
                            label: 'Credits & History',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  EwCard(
                    backgroundColor: AppColors.surfaceVariant,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.primaryNavy,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Account plans and credit balances are managed via your business web portal.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
