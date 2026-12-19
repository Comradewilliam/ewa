import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/notification_models.dart';
import 'notifications_controller.dart';

/// Native Notifications inbox (`GET /api/v1/notifications`) and Push Token
/// registration status card (`POST /api/v1/devices/push-token`).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final TextEditingController _searchController;
  bool _pushEnabled = false;
  bool _isUpdatingPush = false;
  String? _pushStatusNote;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(notificationsInboxProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationsInboxProvider.notifier).loadInitial();
      _checkPushProvisioning();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkPushProvisioning() async {
    final token = await ref.read(pushTokenProvider).getDevicePushToken();
    if (!mounted) return;
    setState(() {
      _pushStatusNote = (token == null || token.trim().isEmpty)
          ? 'Push token not yet provisioned on this build.'
          : 'Device push token ready for registration.';
    });
  }

  Future<void> _togglePush(bool nextEnabled) async {
    if (_isUpdatingPush) return;
    final token = await ref.read(pushTokenProvider).getDevicePushToken();
    if (!mounted) return;
    if (token == null || token.trim().isEmpty) {
      setState(() {
        _pushEnabled = false;
        _pushStatusNote = 'Push token not yet provisioned on this build.';
      });
      return;
    }

    setState(() => _isUpdatingPush = true);
    try {
      final result = await ref
          .read(notificationRepositoryProvider)
          .registerPushToken(token: token, enabled: nextEnabled);
      if (!mounted) return;
      setState(() {
        _pushEnabled = nextEnabled && result.registered;
        _pushStatusNote = nextEnabled
            ? 'Push notifications enabled for this device.'
            : 'Push notifications disabled for this device.';
        _isUpdatingPush = false;
      });
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _isUpdatingPush = false;
        _pushStatusNote = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUpdatingPush = false;
        _pushStatusNote = 'Unable to update push notification preference.';
      });
    }
  }

  void _submitSearch() {
    ref
        .read(notificationsInboxProvider.notifier)
        .search(_searchController.text);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(notificationsInboxProvider.notifier).search('');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsInboxProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: EwCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: AppColors.primaryNavy,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Push Notifications',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _pushStatusNote ??
                                'Push token not yet provisioned on this build.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _pushEnabled,
                      onChanged: _isUpdatingPush ? null : _togglePush,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _submitSearch(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search notifications...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear notification search',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: _clearSearch,
                              )
                            : null,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Search notifications',
                    onPressed: state.isLoading ? null : _submitSearch,
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, NotificationsInboxState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(message: 'Loading notifications...');
    }

    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Notifications Access Restricted',
        message: state.error?.message ??
            'Your account does not currently have permission to view notifications.',
        icon: Icons.lock_outline_rounded,
        retryLabel: 'Retry',
        onRetry: () => ref.read(notificationsInboxProvider.notifier).refresh(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Notifications',
        message: state.error!.message,
        onRetry: () => ref.read(notificationsInboxProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () =>
            ref.read(notificationsInboxProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            EwEmptyStateView(
              title: 'No Notifications',
              message: 'In-app alerts and account notices will appear here.',
              icon: Icons.notifications_none_rounded,
              actionLabel: 'Refresh',
              onAction: () =>
                  ref.read(notificationsInboxProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(notificationsInboxProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length +
            (state.canLoadMore || state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            return _NotificationCard(item: state.items[index]);
          }
          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EwLoadingIndicator(message: 'Loading more...'),
            );
          }
          return Center(
            child: EwSecondaryButton(
              label: 'Load more notifications',
              onPressed: () => ref
                  .read(notificationsInboxProvider.notifier)
                  .loadNextPage(),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final AppNotificationSummary item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EwCard(
      padding: const EdgeInsets.all(14),
      backgroundColor: item.isRead ? AppColors.surface : AppColors.infoSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title ?? 'Account Notification',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!item.isRead)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryNavy,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          if (item.message != null) ...[
            const SizedBox(height: 4),
            Text(
              item.message!,
              style: textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
          ],
          if (item.createdAtRaw != null) ...[
            const SizedBox(height: 6),
            Text(
              item.createdAtRaw!,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
