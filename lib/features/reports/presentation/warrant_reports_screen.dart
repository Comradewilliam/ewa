import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../web_session/presentation/web_session_providers.dart';
import '../data/reports_repository.dart';
import '../domain/report_models.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ApiReportsRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

final warrantReportProvider =
    FutureProvider.autoDispose<WarrantReportSummary>((ref) async {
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
      message: 'Authentication is required to view warrant reports.',
      code: 'session_not_ready',
    );
  }
  return ref
      .watch(reportsRepositoryProvider)
      .fetchWarrantReport(storeId: scope.activeStoreId);
});

/// Native Warrant Reports summary screen (`GET /api/v1/reports/warrants`).
class WarrantReportsScreen extends ConsumerWidget {
  const WarrantReportsScreen({super.key});

  Future<void> _openWebReports(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: 'reports');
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
            content: Text('Unable to open web reports portal. Please retry.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(warrantReportProvider);
    final isOwner = ref.watch(authControllerProvider).role ==
        FoundationUserRole.businessOwner;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Warrant Reports')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(warrantReportProvider);
            await ref
                .read(warrantReportProvider.future)
                .then((_) {}, onError: (_, _) {});
          },
          child: reportAsync.when(
            loading: () =>
                const EwLoadingIndicator(message: 'Loading warrant reports...'),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 48),
                EwErrorStateView(
                  title: error is ForbiddenException
                      ? 'Reports Access Restricted'
                      : 'Unable to Load Reports',
                  message: error is AppException
                      ? error.message
                      : 'Unable to load warrant reports right now.',
                  icon: error is ForbiddenException
                      ? Icons.lock_outline_rounded
                      : Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(warrantReportProvider),
                ),
              ],
            ),
            data: (report) {
              final activePct = (report.activeRatio * 100).round();
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: EwKpiCard(
                          title: 'Total Warrants',
                          value: '${report.total}',
                          icon: Icons.verified_user_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EwKpiCard(
                          title: 'Active',
                          value: '${report.active}',
                          icon: Icons.check_circle_outline_rounded,
                          accentColor: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EwKpiCard(
                          title: 'Revoked',
                          value: '${report.revoked}',
                          icon: Icons.cancel_outlined,
                          accentColor: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  EwCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Active Warranty Ratio',
                              style: textTheme.titleMedium,
                            ),
                            const Spacer(),
                            Text(
                              '$activePct%',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: report.activeRatio,
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(8),
                          color: AppColors.success,
                          backgroundColor: AppColors.surfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${report.active} of ${report.total} recorded warranties are currently active.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isOwner) ...[
                    const SizedBox(height: 14),
                    EwCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Full Analytics & CSV Export',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Open the web reports portal for date-range filtering, 7 analytical charts, and CSV exports.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          EwSecondaryButton(
                            label: 'Open Full Reports in Web Portal',
                            onPressed: () => _openWebReports(context, ref),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
