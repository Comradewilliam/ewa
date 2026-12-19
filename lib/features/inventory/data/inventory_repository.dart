import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/inventory_models.dart';

/// Repository contract for `GET /api/v1/stock/products` and
/// `POST /api/v1/stock/receipts`.
abstract class InventoryRepository {
  Future<PaginatedListData<StockProductSummary>> listProducts({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });

  Future<StockReceiptResult> createStockReceipt(
    StockReceiptCreateRequest request, {
    required String idempotencyKey,
  });
}

/// Official API implementation backed by [ApiClient], [SuccessEnvelope], and
/// [PaginatedListData].
class ApiInventoryRepository implements InventoryRepository {
  ApiInventoryRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<PaginatedListData<StockProductSummary>> listProducts({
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

    return apiClient.request<PaginatedListData<StockProductSummary>>(
      '/stock/products',
      method: 'GET',
      queryParameters: queryParameters,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /stock/products.',
          );
        }
        final envelope =
            SuccessEnvelope.fromJson<PaginatedListData<StockProductSummary>>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing ListData object in /stock/products response.',
              );
            }
            return PaginatedListData.fromJson<StockProductSummary>(
              Map<String, dynamic>.from(data),
              StockProductSummary.fromJson,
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
  Future<StockReceiptResult> createStockReceipt(
    StockReceiptCreateRequest request, {
    required String idempotencyKey,
  }) {
    return apiClient.request<StockReceiptResult>(
      '/stock/receipts',
      method: 'POST',
      data: request.toJson(),
      idempotencyKey: idempotencyKey,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for POST /stock/receipts.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<StockReceiptResult>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is Map) {
              return StockReceiptResult.fromJson(
                Map<String, dynamic>.from(data),
              );
            }
            return const StockReceiptResult();
          },
        );
        return envelope.data;
      },
    );
  }
}
