import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/warrant_models.dart';

/// Read-only repository contract for `GET /api/v1/warrants`.
abstract class WarrantRepository {
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
  });
}

/// Official API implementation backed by [ApiClient], [SuccessEnvelope], and
/// [PaginatedListData].
class ApiWarrantRepository implements WarrantRepository {
  ApiWarrantRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
  }) {
    final cleanSearch = search?.trim();
    final queryParameters = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (cleanSearch != null && cleanSearch.isNotEmpty) 'search': cleanSearch,
      'store_id': ?storeId,
    };

    return apiClient.request<PaginatedListData<WarrantSummary>>(
      '/warrants',
      method: 'GET',
      queryParameters: queryParameters,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /warrants.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<PaginatedListData<WarrantSummary>>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing ListData object in /warrants response.',
              );
            }
            return PaginatedListData.fromJson<WarrantSummary>(
              Map<String, dynamic>.from(data),
              WarrantSummary.fromJson,
            );
          },
        );
        return envelope.data;
      },
    );
  }
}
