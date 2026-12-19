import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/customer_models.dart';

/// Read-only repository contract for `GET /api/v1/customers`.
abstract class CustomerRepository {
  Future<PaginatedListData<CustomerSummary>> listCustomers({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });
}

/// Official API implementation backed by [ApiClient] and [PaginatedListData].
class ApiCustomerRepository implements CustomerRepository {
  ApiCustomerRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<PaginatedListData<CustomerSummary>> listCustomers({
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

    return apiClient.request<PaginatedListData<CustomerSummary>>(
      '/customers',
      method: 'GET',
      queryParameters: queryParameters,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /customers.',
          );
        }
        final envelope =
            SuccessEnvelope.fromJson<PaginatedListData<CustomerSummary>>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing ListData object in /customers response.',
              );
            }
            return PaginatedListData.fromJson<CustomerSummary>(
              Map<String, dynamic>.from(data),
              CustomerSummary.fromJson,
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
