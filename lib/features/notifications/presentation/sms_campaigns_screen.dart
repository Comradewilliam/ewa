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
import '../../web_session/presentation/web_session_providers.dart';
import '../domain/sms_campaign_models.dart';

abstract class SmsCampaignsRepository {
  Future<PaginatedListData<SmsCampaignSummary>> listCampaigns({
    int page = 1,
    int perPage = 20,
    String? search,
    String? cursor,
  });
}

class ApiSmsCampaignsRepository implements SmsCampaignsRepository {
  ApiSmsCampaignsRepository({required this.apiClient});
  final ApiClient apiClient;

  @override
  Future<PaginatedListData<SmsCampaignSummary>> listCampaigns({
    int page = 1,
    int perPage = 20,
    String? search,
    String? cursor,
  }) {
    final cleanSearch = search?.trim();
    final cleanCursor = cursor?.trim();
    return apiClient.request<PaginatedListData<SmsCampaignSummary>>(
      '/sms/campaigns',
      method: 'GET',
      queryParameters: <String, dynamic>{
        if (cleanCursor != null && cleanCursor.isNotEmpty)
          'cursor': cleanCursor
        else
          'page': page,
        'per_page': perPage,
        if (cleanSearch != null && cleanSearch.isNotEmpty)
          'search': cleanSearch,
      },
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope for /sms/campaigns.',
          );
        }
        return SuccessEnvelope.fromJson<PaginatedListData<SmsCampaignSummary>>(
          Map<String, dynamic>.from(raw),
          (data) => PaginatedListData.fromJson<SmsCampaignSummary>(
            Map<String, dynamic>.from(data! as Map),
            SmsCampaignSummary.fromJson,
            requestedPage: page,
            requestedPerPage: perPage,
          ),
        ).data;
      },
    );
  }
}

final smsCampaignsRepositoryProvider = Provider<SmsCampaignsRepository>((ref) {
  return ApiSmsCampaignsRepository(apiClient: ref.watch(apiClientProvider));
});

final smsCampaignsProvider =
    FutureProvider.autoDispose<PaginatedListData<SmsCampaignSummary>>(
  (ref) async {
    final scope = ref.watch(
      authControllerProvider.select(
        (s) => (
          isAuthenticated: s.isAuthenticated,
          userId: s.context?.user['id'],
          businessId: s.context?.business['id'],
        ),
      ),
    );
    if (!scope.isAuthenticated) {
      throw const UnauthorizedException(
        message: 'Authentication is required to view SMS campaigns.',
        code: 'session_not_ready',
      );
    }
    return ref.watch(smsCampaignsRepositoryProvider).listCampaigns();
  },
);

/// Native read-only SMS Campaigns screen (`GET /api/v1/sms/campaigns`) with
/// Owner web-portal shortcut to compose/send campaigns in `sms`.
class SmsCampaignsScreen extends ConsumerWidget {
  const SmsCampaignsScreen({super.key});

  Future<void> _openSmsPortal(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: 'sms');
    } on AppException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaignsAsync = ref.watch(smsCampaignsProvider);
    final isOwner = ref.watch(authControllerProvider).role ==
        FoundationUserRole.businessOwner;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SMS Campaigns'),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Compose SMS in Web Portal',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => _openSmsPortal(context, ref),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(smsCampaignsProvider);
            await ref
                .read(smsCampaignsProvider.future)
                .then((_) {}, onError: (_, _) {});
          },
          child: campaignsAsync.when(
            loading: () =>
                const EwLoadingIndicator(message: 'Loading SMS campaigns...'),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 48),
                EwErrorStateView(
                  title: error is ForbiddenException
                      ? 'SMS Campaigns Restricted'
                      : 'Unable to Load SMS Campaigns',
                  message: error is AppException
                      ? error.message
                      : 'Unable to load SMS campaigns right now.',
                  icon: error is ForbiddenException
                      ? Icons.lock_outline_rounded
                      : Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(smsCampaignsProvider),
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
                      title: 'No SMS Campaigns Yet',
                      message:
                          'Sent Bulk SMS campaigns will appear here.',
                      icon: Icons.sms_outlined,
                      actionLabel: isOwner ? 'Compose in Web Portal' : 'Refresh',
                      onAction: isOwner
                          ? () => _openSmsPortal(context, ref)
                          : () => ref.invalidate(smsCampaignsProvider),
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
                  final c = page.items[index];
                  return EwCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title ?? 'SMS Campaign',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (c.message != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            c.message!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          children: [
                            if (c.recipientCount != null)
                              Text(
                                '${c.recipientCount} recipients',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            if (c.status != null)
                              Text(
                                c.status!.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.info,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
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
