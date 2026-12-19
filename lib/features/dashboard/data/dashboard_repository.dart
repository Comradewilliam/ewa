import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/dashboard_models.dart';

/// Read-only repository contract for `GET /api/v1/dashboard`.
abstract class DashboardRepository {
  Future<DashboardData> fetchDashboard({int? storeId});
}

/// Official API implementation backed by [ApiClient] and [SuccessEnvelope].
class ApiDashboardRepository implements DashboardRepository {
  ApiDashboardRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<DashboardData> fetchDashboard({int? storeId}) {
    return apiClient.request<DashboardData>(
      '/dashboard',
      method: 'GET',
      queryParameters: storeId != null
          ? <String, dynamic>{'store_id': storeId}
          : null,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /dashboard.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<DashboardData>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing Dashboard data object in /dashboard response.',
              );
            }
            return DashboardData.fromJson(Map<String, dynamic>.from(data));
          },
        );
        return envelope.data;
      },
    );
  }
}
