import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/credit_models.dart';

/// Read-only repository contract for `GET /api/v1/credits/balances`.
abstract class CreditsRepository {
  Future<CreditBalancesData> fetchBalances();
}

/// Official API implementation backed by [ApiClient] and [SuccessEnvelope].
class ApiCreditsRepository implements CreditsRepository {
  ApiCreditsRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<CreditBalancesData> fetchBalances() {
    return apiClient.request<CreditBalancesData>(
      '/credits/balances',
      method: 'GET',
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /credits/balances.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<CreditBalancesData>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing CreditBalances data object in /credits/balances response.',
              );
            }
            return CreditBalancesData.fromJson(Map<String, dynamic>.from(data));
          },
        );
        return envelope.data;
      },
    );
  }
}
