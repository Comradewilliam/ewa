import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/sales_models.dart';

/// Repository contract for `GET /api/v1/sales` and `POST /api/v1/sales`.
abstract class SalesRepository {
  Future<PaginatedListData<SaleSummary>> listSales({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });

  Future<CreatedSaleResult> createSale(
    CreateSaleRequest request, {
    required String idempotencyKey,
  });
}

/// Official API implementation backed by [ApiClient], [SuccessEnvelope], and
/// [PaginatedListData].
class ApiSalesRepository implements SalesRepository {
  ApiSalesRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<PaginatedListData<SaleSummary>> listSales({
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

    return apiClient.request<PaginatedListData<SaleSummary>>(
      '/sales',
      method: 'GET',
      queryParameters: queryParameters,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /sales.',
          );
        }
        final envelope =
            SuccessEnvelope.fromJson<PaginatedListData<SaleSummary>>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing ListData object in /sales response.',
              );
            }
            return PaginatedListData.fromJson<SaleSummary>(
              Map<String, dynamic>.from(data),
              SaleSummary.fromJson,
              requestedPage: page,
              requestedPerPage: perPage,
            );
          },
        );
        return envelope.data;
      },
    );
  }

  @override
  Future<CreatedSaleResult> createSale(
    CreateSaleRequest request, {
    required String idempotencyKey,
  }) {
    return apiClient.request<CreatedSaleResult>(
      '/sales',
      method: 'POST',
      data: request.toJson(),
      idempotencyKey: idempotencyKey,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for POST /sales.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<CreatedSaleResult>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is Map) {
              return CreatedSaleResult.fromJson(
                Map<String, dynamic>.from(data),
              );
            }
            return const CreatedSaleResult();
          },
        );
        return envelope.data;
      },
    );
  }
}
