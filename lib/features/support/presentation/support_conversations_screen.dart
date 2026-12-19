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
import '../domain/support_models.dart';

abstract class SupportRepository {
  Future<PaginatedListData<SupportConversationSummary>> listConversations({
    int page = 1,
    int perPage = 20,
    String? cursor,
  });
}

class ApiSupportRepository implements SupportRepository {
  ApiSupportRepository({required this.apiClient});
  final ApiClient apiClient;

  @override
  Future<PaginatedListData<SupportConversationSummary>> listConversations({
    int page = 1,
    int perPage = 20,
    String? cursor,
  }) {
    final cleanCursor = cursor?.trim();
    return apiClient.request<PaginatedListData<SupportConversationSummary>>(
      '/support/conversations',
      method: 'GET',
      queryParameters: <String, dynamic>{
        if (cleanCursor != null && cleanCursor.isNotEmpty)
          'cursor': cleanCursor
        else
          'page': page,
        'per_page': perPage,
      },
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope for /support/conversations.',
          );
        }
        return SuccessEnvelope.fromJson<
            PaginatedListData<SupportConversationSummary>>(
          Map<String, dynamic>.from(raw),
          (data) => PaginatedListData.fromJson<SupportConversationSummary>(
            Map<String, dynamic>.from(data! as Map),
            SupportConversationSummary.fromJson,
            requestedPage: page,
            requestedPerPage: perPage,
          ),
        ).data;
      },
    );
  }
}

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  return ApiSupportRepository(apiClient: ref.watch(apiClientProvider));
});

final supportConversationsProvider =
    FutureProvider.autoDispose<PaginatedListData<SupportConversationSummary>>(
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
        message: 'Authentication is required to view support conversations.',
        code: 'session_not_ready',
      );
    }
    return ref.watch(supportRepositoryProvider).listConversations();
  },
);

/// Native read-only Support Conversations screen (`GET /api/v1/support/conversations`)
/// with Owner web-portal shortcut to reply in `support`.
class SupportConversationsScreen extends ConsumerWidget {
  const SupportConversationsScreen({super.key});

  Future<void> _openSupportPortal(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(webSessionHandoffServiceProvider)
          .openModule(module: 'support');
    } on AppException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convAsync = ref.watch(supportConversationsProvider);
    final isOwner = ref.watch(authControllerProvider).role ==
        FoundationUserRole.businessOwner;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Support Conversations'),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Open Support Chat in Web Portal',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => _openSupportPortal(context, ref),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(supportConversationsProvider);
            await ref
                .read(supportConversationsProvider.future)
                .then((_) {}, onError: (_, _) {});
          },
          child: convAsync.when(
            loading: () => const EwLoadingIndicator(
              message: 'Loading support conversations...',
            ),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 48),
                EwErrorStateView(
                  title: error is ForbiddenException
                      ? 'Support Access Restricted'
                      : 'Unable to Load Support',
                  message: error is AppException
                      ? error.message
                      : 'Unable to load support conversations right now.',
                  icon: error is ForbiddenException
                      ? Icons.lock_outline_rounded
                      : Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(supportConversationsProvider),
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
                      title: 'No Support Conversations',
                      message: 'Your support tickets and replies will appear here.',
                      icon: Icons.support_agent_rounded,
                      actionLabel: isOwner ? 'Open Support Portal' : 'Refresh',
                      onAction: isOwner
                          ? () => _openSupportPortal(context, ref)
                          : () => ref.invalidate(supportConversationsProvider),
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
                  return EwCard(
                    padding: const EdgeInsets.all(14),
                    onTap: isOwner ? () => _openSupportPortal(context, ref) : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.subject ?? 'Support Conversation',
                                style: Theme.of(context).textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (item.status != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.infoSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  item.status!.toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.info,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          children: [
                            if (item.category != null)
                              Text(
                                'Category: ${item.category}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            if (item.priority != null)
                              Text(
                                'Priority: ${item.priority!.toUpperCase()}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (item.lastMessageAt != null)
                              Text(
                                'Last: ${item.lastMessageAt}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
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
