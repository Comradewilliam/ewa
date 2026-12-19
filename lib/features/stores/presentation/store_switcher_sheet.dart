import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/domain/auth_models.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';

/// Multi-store context switcher button (`PUT /api/v1/context/store`).
///
/// Single-location guard: strictly renders nothing when the account has `<= 1`
/// stores so single-location accounts never trigger `422 invalid_store`.
class StoreSwitcherButton extends ConsumerStatefulWidget {
  const StoreSwitcherButton({
    super.key,
    required this.authState,
    required this.allowAllStores,
  });

  final AuthState authState;
  final bool allowAllStores;

  @override
  ConsumerState<StoreSwitcherButton> createState() =>
      _StoreSwitcherButtonState();
}

class _StoreSwitcherButtonState extends ConsumerState<StoreSwitcherButton> {
  bool _isSwitching = false;

  Future<void> _openStoreSheet() async {
    final ctx = widget.authState.context;
    if (ctx == null || ctx.stores.length <= 1 || _isSwitching) return;

    final selection = await showModalBottomSheet<_StoreSelection>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Switch Active Store',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Dashboard, warrants, and customers will refresh for the selected branch.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                if (widget.allowAllStores)
                  ListTile(
                    leading: const Icon(Icons.apps_rounded),
                    title: const Text('All Allowed Stores'),
                    trailing: ctx.activeStoreId == null
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primaryNavy,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(
                      const _StoreSelection.all(),
                    ),
                  ),
                for (final store in ctx.stores)
                  ListTile(
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(store.name),
                    subtitle: Text('Store #${store.id}'),
                    trailing: ctx.activeStoreId == store.id
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primaryNavy,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(
                      _StoreSelection.store(store.id),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (selection == null || !mounted) return;
    if (selection.allStores && ctx.activeStoreId == null) return;
    if (!selection.allStores && selection.storeId == ctx.activeStoreId) return;

    setState(() => _isSwitching = true);
    try {
      await ref.read(authControllerProvider.notifier).switchActiveStore(
            storeId: selection.storeId,
            allStores: selection.allStores,
          );
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Unable to switch active store. Please try again.'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSwitching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stores = widget.authState.context?.stores ?? const <StoreSummary>[];
    if (stores.length <= 1) {
      return const SizedBox.shrink();
    }

    return IconButton(
      tooltip: 'Switch active store',
      onPressed: _isSwitching ? null : _openStoreSheet,
      icon: _isSwitching
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.secondaryGold,
              ),
            )
          : const Icon(Icons.swap_horiz_rounded),
    );
  }
}

class _StoreSelection {
  const _StoreSelection._({this.storeId, required this.allStores});
  const _StoreSelection.all() : this._(allStores: true);
  const _StoreSelection.store(int id) : this._(storeId: id, allStores: false);

  final int? storeId;
  final bool allStores;
}
