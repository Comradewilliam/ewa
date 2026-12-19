import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/api_envelopes.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/finance_models.dart';

abstract class FinanceRepository {
  Future<PaginatedListData<FinanceEntrySummary>> listEntries({
    int page = 1,
    int perPage = 20,
    int? storeId,
    String? cursor,
  });
}

class ApiFinanceRepository implements FinanceRepository {
  ApiFinanceRepository({required this.apiClient});
  final ApiClient apiClient;

  @override
  Future<PaginatedListData<FinanceEntrySummary>> listEntries({
    int page = 1,
    int perPage = 20,
    int? storeId,
    String? cursor,
  }) {
    final cleanCursor = cursor?.trim();
    return apiClient.request<PaginatedListData<FinanceEntrySummary>>(
      '/finance/entries',
      method: 'GET',
      queryParameters: <String, dynamic>{
        if (cleanCursor != null && cleanCursor.isNotEmpty)
          'cursor': cleanCursor
        else
          'page': page,
        'per_page': perPage,
        'store_id': ?storeId,
      },
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope for /finance/entries.',
          );
        }
        return SuccessEnvelope.fromJson<PaginatedListData<FinanceEntrySummary>>(
          Map<String, dynamic>.from(raw),
          (data) => PaginatedListData.fromJson<FinanceEntrySummary>(
            Map<String, dynamic>.from(data! as Map),
            FinanceEntrySummary.fromJson,
            requestedPage: page,
            requestedPerPage: perPage,
          ),
        ).data;
      },
    );
  }
}

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return ApiFinanceRepository(apiClient: ref.watch(apiClientProvider));
});

final financeEntriesProvider =
    FutureProvider.autoDispose<PaginatedListData<FinanceEntrySummary>>(
  (ref) async {
    final auth = ref.watch(authControllerProvider);
    if (!auth.isAuthenticated) {
      throw const UnauthorizedException(
        message: 'Authentication is required to view finance entries.',
        code: 'session_not_ready',
      );
    }
    final isOwner = auth.role == FoundationUserRole.businessOwner;
    final permissions = auth.context?.permissions ?? const <String>[];
    if (!isOwner && !permissions.contains('view_financial_reports')) {
      throw const ForbiddenException(
        message:
            'Financial ledger entries require Owner access or View Financial Reports permission.',
      );
    }
    return ref.watch(financeRepositoryProvider).listEntries(
          storeId: auth.context?.activeStoreId,
        );
  },
);

/// Native read-only Finance Entries screen (`GET /api/v1/finance/entries`).
///
/// Strictly RBAC-guarded: Owners or Cashiers with `view_financial_reports` only.
class FinanceEntriesScreen extends ConsumerWidget {
  const FinanceEntriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(financeEntriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Finance Ledger')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(financeEntriesProvider);
            await ref
                .read(financeEntriesProvider.future)
                .then((_) {}, onError: (_, _) {});
          },
          child: entriesAsync.when(
            loading: () =>
                const EwLoadingIndicator(message: 'Loading finance ledger...'),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 48),
                EwErrorStateView(
                  title: error is ForbiddenException
                      ? 'Finance Access Restricted'
                      : 'Unable to Load Finance Ledger',
                  message: error is AppException
                      ? error.message
                      : 'Unable to load finance entries right now.',
                  icon: error is ForbiddenException
                      ? Icons.lock_outline_rounded
                      : Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(financeEntriesProvider),
                ),
              ],
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 48),
                    EwEmptyStateView(
                      title: 'No Finance Entries',
                      message:
                          'Recorded expenses and other-income entries will appear here.',
                      icon: Icons.account_balance_wallet_outlined,
                      actionLabel: 'Refresh',
                      onAction: () => ref.invalidate(financeEntriesProvider),
                    ),
                  ],
                );
              }
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: page.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = page.items[index];
                  final isExpense =
                      (item.entryType ?? '').toLowerCase().contains('expense');
                  return EwCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.description ??
                                    item.category ??
                                    'Finance Entry',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${(item.entryType ?? 'ENTRY').toUpperCase()}${item.entryDateRaw != null ? ' • ${item.entryDateRaw}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.amount != null)
                          Text(
                            'TZS ${item.amount!.toStringAsFixed(0)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: isExpense
                                      ? AppColors.error
                                      : AppColors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
