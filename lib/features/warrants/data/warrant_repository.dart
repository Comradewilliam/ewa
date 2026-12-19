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
    String? cursor,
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
    String? cursor,
  }) {
    final cleanSearch = search?.trim();
    final cleanCursor = cursor?.trim();
    final queryParameters = <String, dynamic>{
      if (cleanCursor != null && cleanCursor.isNotEmpty)
        'cursor': cleanCursor
      else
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
              requestedPage: page,
              requestedPerPage: perPage,
            );
          },
        );
        return envelope.data;
      },
    );
  }
}
