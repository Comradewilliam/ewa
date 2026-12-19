import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/credit_models.dart';
import '../domain/subscription_models.dart';

/// Read-only repository contract for `GET /api/v1/credits/balances` and
/// `GET /api/v1/subscriptions/status`.
abstract class CreditsRepository {
  Future<CreditBalancesData> fetchBalances();
  Future<SubscriptionStatusData> fetchSubscriptionStatus();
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

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() {
    return apiClient.request<SubscriptionStatusData>(
      '/subscriptions/status',
      method: 'GET',
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /subscriptions/status.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<SubscriptionStatusData>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing SubscriptionStatus data object.',
              );
            }
            return SubscriptionStatusData.fromJson(
              Map<String, dynamic>.from(data),
            );
          },
        );
        return envelope.data;
      },
    );
  }
}
