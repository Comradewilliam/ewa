import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/report_models.dart';

/// Read-only repository contract for `GET /api/v1/reports/warrants`.
abstract class ReportsRepository {
  Future<WarrantReportSummary> fetchWarrantReport({int? storeId});
}

/// Official API implementation backed by [ApiClient] and [SuccessEnvelope].
class ApiReportsRepository implements ReportsRepository {
  ApiReportsRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<WarrantReportSummary> fetchWarrantReport({int? storeId}) {
    return apiClient.request<WarrantReportSummary>(
      '/reports/warrants',
      method: 'GET',
      queryParameters: storeId != null
          ? <String, dynamic>{'store_id': storeId}
          : null,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /reports/warrants.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<WarrantReportSummary>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing report data object in /reports/warrants response.',
              );
            }
            return WarrantReportSummary.fromJson(
              Map<String, dynamic>.from(data),
            );
          },
        );
        return envelope.data;
      },
    );
  }
}
