import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/credits_repository.dart';
import '../domain/credit_models.dart';

final creditsRepositoryProvider = Provider<CreditsRepository>((ref) {
  return ApiCreditsRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

/// Read-only Credit Balances provider (`GET /api/v1/credits/balances`) scoped
/// to the authenticated session in [authControllerProvider].
final creditBalancesProvider =
    FutureProvider.autoDispose<CreditBalancesData>((ref) async {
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
      message: 'Authentication is required to load credit balances.',
      code: 'session_not_ready',
    );
  }

  final repository = ref.watch(creditsRepositoryProvider);
  return repository.fetchBalances();
});
