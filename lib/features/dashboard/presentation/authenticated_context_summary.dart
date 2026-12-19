import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_models.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';

/// Shared read-only widget displaying the authenticated backend `Context`
/// (`user`, `business`, `stores`, `active_store_id`, `permissions`) without
/// mutating any business records.
class AuthenticatedContextSummary extends ConsumerStatefulWidget {
  const AuthenticatedContextSummary({
    super.key,
    required this.authState,
    this.headerChildren = const <Widget>[],
  });

  final AuthState authState;
  final List<Widget> headerChildren;

  @override
  ConsumerState<AuthenticatedContextSummary> createState() =>
      _AuthenticatedContextSummaryState();
}

class _AuthenticatedContextSummaryState
    extends ConsumerState<AuthenticatedContextSummary> {
  bool _isRefreshingContext = false;
  String? _statusMessage;
  bool _statusIsError = false;

  Future<void> _verifyContext({required bool useMeEndpoint}) async {
    if (_isRefreshingContext) return;
    setState(() {
      _isRefreshingContext = true;
      _statusMessage = null;
      _statusIsError = false;
    });

    final endpointLabel = useMeEndpoint ? 'GET /me' : 'GET /context';
    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .refreshSessionContext(useMeEndpoint: useMeEndpoint);
      if (!mounted) return;
      if (result != null) {
        setState(() {
          _statusMessage =
              '$endpointLabel verified (${result.stores.length} stores, ${result.permissions.length} permissions).';
          _statusIsError = false;
        });
      }
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _statusMessage = '$endpointLabel failed: ${error.message}';
        _statusIsError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage = '$endpointLabel failed unexpectedly.';
        _statusIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isRefreshingContext = false);
      }
    }
  }

  static String _displayValue(Object? raw, String fallback) {
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static String _resolveActiveStoreLabel(UserContext? ctx) {
    if (ctx == null) return 'Not specified';
    final activeId = ctx.activeStoreId;
    if (activeId == null) {
      return ctx.stores.isEmpty ? 'None assigned' : 'All Allowed Stores';
    }
    for (final store in ctx.stores) {
      if (store.id == activeId) {
        return '${store.name} (#${store.id})';
      }
    }
    return 'Store #$activeId';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ctx = widget.authState.context;
    final roleLabel = widget.authState.role?.displayLabel ?? 'Unknown Role';
    final userName = _displayValue(
      ctx?.user['name'] ?? ctx?.user['full_name'],
      'Authenticated Account',
    );
    final backendRole = _displayValue(
      ctx?.user['role'],
      'Unmapped',
    );
    final businessName = _displayValue(
      ctx?.business['name'],
      'eWarrant Business',
    );
    final stores = ctx?.stores ?? const <StoreSummary>[];
    final permissions = ctx?.permissions ?? const <String>[];

    final children = <Widget>[
        ...widget.headerChildren,
        EwCard(
          backgroundColor: AppColors.secondaryGoldSoft,
          borderColor: AppColors.secondaryGoldDark,
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.primaryNavyDark,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Authenticated via Official eWarrant API ($roleLabel). Read-only context session verified; business write operations remain disabled.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavyDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Account & Business Context', style: textTheme.titleMedium),
              const SizedBox(height: 10),
              _ContextInfoRow(label: 'User', value: userName),
              _ContextInfoRow(label: 'App Shell', value: roleLabel),
              _ContextInfoRow(label: 'Backend Role', value: backendRole),
              _ContextInfoRow(label: 'Business', value: businessName),
              _ContextInfoRow(
                label: 'Active Store',
                value: _resolveActiveStoreLabel(ctx),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: EwKpiCard(
                title: 'Allowed Stores',
                value: '${stores.length}',
                subtitle: 'From Context.stores',
                icon: Icons.storefront_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: EwKpiCard(
                title: 'Permissions',
                value: '${permissions.length}',
                subtitle: 'From Context.permissions',
                icon: Icons.security_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        EwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Allowed Stores', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              if (stores.isEmpty)
                Text(
                  'No stores returned in Context.stores.',
                  style: textTheme.bodyMedium,
                )
              else
                ...stores.map(
                  (store) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          store.id == ctx?.activeStoreId
                              ? Icons.check_circle_rounded
                              : Icons.store_outlined,
                          size: 18,
                          color: AppColors.primaryNavy,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${store.name} (ID: ${store.id})',
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Backend Permissions', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              if (permissions.isEmpty)
                Text(
                  'No explicit permission keys returned in Context.permissions.',
                  style: textTheme.bodyMedium,
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: permissions
                      .map(
                        (perm) => Chip(
                          label: Text(perm),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(growable: false),
                ),
            ],
          ),
        ),
        if (!widget.authState.isMockSession) ...[
          const SizedBox(height: 12),
          EwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Read-Only Session Verification',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Verify live /context and /me responses without modifying any business records.',
                  style: textTheme.bodyMedium,
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _statusMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: _statusIsError
                          ? AppColors.error
                          : AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: EwSecondaryButton(
                        label: 'Refresh /context',
                        onPressed: _isRefreshingContext
                            ? null
                            : () => _verifyContext(useMeEndpoint: false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: EwSecondaryButton(
                        label: 'Verify /me',
                        onPressed: _isRefreshingContext
                            ? null
                            : () => _verifyContext(useMeEndpoint: true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: children,
    );
  }
}

class _ContextInfoRow extends StatelessWidget {
  const _ContextInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
