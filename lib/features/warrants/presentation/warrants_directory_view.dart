import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/network/endpoint_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../qr_scanner/presentation/qr_scanner_screen.dart';
import '../../web_session/presentation/web_session_providers.dart';
import '../domain/warrant_models.dart';
import 'create_warrant_screen.dart';
import 'warrants_controller.dart';

/// Searchable, paginated read-only Warrants directory (`GET /api/v1/warrants`).
///
/// Used by both Business Owner and Cashier shells. When [isCashier] is true,
/// owner-only buying/purchase cost fields are never displayed, and `403`
/// responses render a clean non-destructive permission notice without logout.
class WarrantsDirectoryView extends ConsumerStatefulWidget {
  const WarrantsDirectoryView({
    super.key,
    required this.isCashier,
  });

  final bool isCashier;

  @override
  ConsumerState<WarrantsDirectoryView> createState() =>
      _WarrantsDirectoryViewState();
}

class _WarrantsDirectoryViewState extends ConsumerState<WarrantsDirectoryView> {
  late final TextEditingController _searchController;
  String? _openingWarrantUuid;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(warrantsDirectoryProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(warrantsDirectoryProvider.notifier).loadInitial();
    });
  }

  Future<void> _openWarrantCertificate(WarrantSummary warrant) async {
    if (widget.isCashier) return;
    final uuid = warrant.uuid?.trim();
    if (uuid == null || !EndpointPolicy.isValidUuid(uuid)) return;
    if (_openingWarrantUuid != null) return;

    setState(() => _openingWarrantUuid = uuid);
    try {
      await ref.read(inAppPortalHandoffServiceProvider).openModule(
            context,
            module: 'view-warrant',
            title: 'Warranty Certificate',
            resource: uuid,
          );
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(error.message),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _openWarrantCertificate(warrant),
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: const Text(
              'Unable to open warranty certificate. Please try again.',
            ),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _openWarrantCertificate(warrant),
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _openingWarrantUuid = null);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    ref
        .read(warrantsDirectoryProvider.notifier)
        .search(_searchController.text);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(warrantsDirectoryProvider.notifier).search('');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(warrantsDirectoryProvider);
    final permissions = ref.watch(
      authControllerProvider.select(
        (auth) => auth.context?.permissions ?? const <String>[],
      ),
    );
    final canCreateWarrant =
        !widget.isCashier || permissions.contains('create_warrant');
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _submitSearch(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText:
                            'Search customer, phone, product, or serial...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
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
                    tooltip: 'Search warrants',
                    onPressed: state.isLoading ? null : _submitSearch,
                    icon: const Icon(Icons.search_rounded),
                  ),
                  const SizedBox(width: 6),
                  IconButton.outlined(
                    tooltip: 'Scan QR',
                    onPressed: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const QrScannerScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                  ),
                ],
              ),
            ),
            if (state.pagination != null && state.items.isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'Showing ${state.items.length} of ${state.pagination!.total} warrants',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Page ${state.pagination!.page}/${state.pagination!.totalPages == 0 ? 1 : state.pagination!.totalPages}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _buildBody(context, state),
            ),
          ],
        ),
        if (canCreateWarrant)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const CreateWarrantScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Issue Warrant'),
            ),
          ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, WarrantsDirectoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(
        message: 'Loading warrants...',
      );
    }

    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Warrants Access Restricted',
        message: state.error?.message ??
            'Your account does not currently have permission to view warrants.',
        icon: Icons.lock_outline_rounded,
        retryLabel: 'Retry',
        onRetry: () => ref.read(warrantsDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Warrants',
        message: state.error!.message,
        onRetry: () => ref.read(warrantsDirectoryProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final hasQuery = state.searchQuery.isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => ref.read(warrantsDirectoryProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            EwEmptyStateView(
              title: hasQuery ? 'No Matching Warrants' : 'No Warrants Found',
              message: hasQuery
                  ? 'No warrants matched "${state.searchQuery}". Try another search term.'
                  : 'Issued warranty certificates for this store scope will appear here.',
              icon: Icons.verified_user_outlined,
              actionLabel: hasQuery ? 'Clear search' : 'Refresh',
              onAction: hasQuery
                  ? _clearSearch
                  : () => ref.read(warrantsDirectoryProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(warrantsDirectoryProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length + (state.canLoadMore || state.isLoadingMore || state.error != null ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            final warrant = state.items[index];
            final canOpenInPortal = !widget.isCashier &&
                warrant.uuid != null &&
                EndpointPolicy.isValidUuid(warrant.uuid);
            return _WarrantCard(
              warrant: warrant,
              isCashier: widget.isCashier,
              isOpeningPortal:
                  canOpenInPortal && _openingWarrantUuid == warrant.uuid,
              onOpenInPortal: canOpenInPortal
                  ? () => _openWarrantCertificate(warrant)
                  : null,
            );
          }

          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EwLoadingIndicator(
                message: 'Loading more warrants...',
                centered: true,
              ),
            );
          }

          if (state.error != null) {
            return EwCard(
              backgroundColor: AppColors.errorSoft,
              borderColor: AppColors.error.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.error!.message,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(warrantsDirectoryProvider.notifier)
                        .loadNextPage(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: EwSecondaryButton(
                label: 'Load more warrants',
                onPressed: () =>
                    ref.read(warrantsDirectoryProvider.notifier).loadNextPage(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WarrantCard extends StatelessWidget {
  const _WarrantCard({
    required this.warrant,
    required this.isCashier,
    this.isOpeningPortal = false,
    this.onOpenInPortal,
  });

  final WarrantSummary warrant;
  final bool isCashier;
  final bool isOpeningPortal;
  final VoidCallback? onOpenInPortal;

  static String _formatAmount(double amount) {
    final rounded = amount.truncateToDouble() == amount
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    final parts = rounded.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final remaining = intPart.length - i;
      buffer.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    if (parts.length > 1) {
      buffer
        ..write('.')
        ..write(parts[1]);
    }
    return 'TZS $buffer';
  }

  static String _formatDate(DateTime? parsed, String? raw) {
    if (parsed != null) {
      final y = parsed.year.toString().padLeft(4, '0');
      final m = parsed.month.toString().padLeft(2, '0');
      final d = parsed.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    if (raw != null && raw.isNotEmpty) return raw;
    return '—';
  }

  static (Color fg, Color bg) _statusColors(String? status) {
    final normalized = status?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'active' || 'valid' => (AppColors.success, AppColors.successSoft),
      'expired' => (AppColors.warning, AppColors.warningSoft),
      'void' || 'cancelled' || 'revoked' => (AppColors.error, AppColors.errorSoft),
      _ => (AppColors.info, AppColors.infoSoft),
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusLabel =
        (warrant.status != null && warrant.status!.isNotEmpty)
            ? warrant.status!.toUpperCase()
            : 'RECORDED';
    final (statusFg, statusBg) = _statusColors(warrant.status);

    return EwCard(
      padding: const EdgeInsets.all(14),
      onTap: isOpeningPortal ? null : onOpenInPortal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      warrant.customerName ?? 'Unnamed Customer',
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (warrant.phone != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        warrant.phone!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: textTheme.labelMedium?.copyWith(
                    color: statusFg,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.devices_other_outlined,
                size: 16,
                color: AppColors.primaryNavy,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  warrant.productName ?? 'Product details unavailable',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (warrant.serialNumber != null) ...[
            const SizedBox(height: 4),
            Text(
              'Serial / IMEI: ${warrant.serialNumber}',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MetaBadge(
                icon: Icons.tag_rounded,
                label: 'Ref: ${warrant.displayReference}',
              ),
              if (warrant.issuedAt != null || warrant.issuedAtRaw != null)
                _MetaBadge(
                  icon: Icons.calendar_today_outlined,
                  label: 'Issued: ${_formatDate(warrant.issuedAt, warrant.issuedAtRaw)}',
                ),
              if (warrant.expiresAt != null || warrant.expiresAtRaw != null)
                _MetaBadge(
                  icon: Icons.event_available_outlined,
                  label: 'Expires: ${_formatDate(warrant.expiresAt, warrant.expiresAtRaw)}',
                ),
              // Never display buying_price / purchase_price / cost fields;
              // selling price is shown safely when present.
              if (warrant.price != null)
                _MetaBadge(
                  icon: Icons.payments_outlined,
                  label: _formatAmount(warrant.price!),
                ),
            ],
          ),
          if (!isCashier && onOpenInPortal != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: isOpeningPortal ? null : onOpenInPortal,
                icon: isOpeningPortal
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.description_outlined, size: 16),
                label: const Text('View / Export Certificate'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
        ),
      ],
    );
  }
}
