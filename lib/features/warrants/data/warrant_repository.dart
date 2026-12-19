import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/warrant_form_models.dart';
import '../domain/warrant_models.dart';

/// Repository contract for `/api/v1/warrants`, `/warrants/form-options`,
/// `/customer-suggestions`, and `/product-suggestions`.
abstract class WarrantRepository {
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });

  Future<WarrantFormOptions> fetchFormOptions({int? storeId});

  Future<List<CustomerSuggestion>> suggestCustomers({
    required String search,
    int? storeId,
  });

  Future<List<ProductSuggestion>> suggestProducts({
    required String search,
    bool stockOnly = false,
    int? storeId,
  });

  Future<CreatedWarrantResult> createWarrant(
    CreateWarrantRequest request, {
    required String idempotencyKey,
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
        final envelope =
            SuccessEnvelope.fromJson<PaginatedListData<WarrantSummary>>(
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

  @override
  Future<WarrantFormOptions> fetchFormOptions({int? storeId}) {
    return apiClient.request<WarrantFormOptions>(
      '/warrants/form-options',
      method: 'GET',
      queryParameters: storeId != null
          ? <String, dynamic>{'store_id': storeId}
          : null,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /warrants/form-options.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<WarrantFormOptions>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing form options data object.',
              );
            }
            return WarrantFormOptions.fromJson(
              Map<String, dynamic>.from(data),
            );
          },
        );
        return envelope.data;
      },
    );
  }

  @override
  Future<List<CustomerSuggestion>> suggestCustomers({
    required String search,
    int? storeId,
  }) {
    final cleanSearch = search.trim();
    if (cleanSearch.length < 2) {
      return Future<List<CustomerSuggestion>>.value(
        const <CustomerSuggestion>[],
      );
    }
    return apiClient.request<List<CustomerSuggestion>>(
      '/customer-suggestions',
      method: 'GET',
      queryParameters: <String, dynamic>{
        'search': cleanSearch,
        'store_id': ?storeId,
      },
      parser: (raw) => _parseSuggestionList(raw, CustomerSuggestion.fromJson),
    );
  }

  @override
  Future<List<ProductSuggestion>> suggestProducts({
    required String search,
    bool stockOnly = false,
    int? storeId,
  }) {
    final cleanSearch = search.trim();
    if (cleanSearch.length < 2) {
      return Future<List<ProductSuggestion>>.value(
        const <ProductSuggestion>[],
      );
    }
    return apiClient.request<List<ProductSuggestion>>(
      '/product-suggestions',
      method: 'GET',
      queryParameters: <String, dynamic>{
        'search': cleanSearch,
        if (stockOnly) 'stock_only': 1,
        'store_id': ?storeId,
      },
      parser: (raw) => _parseSuggestionList(raw, ProductSuggestion.fromJson),
    );
  }

  @override
  Future<CreatedWarrantResult> createWarrant(
    CreateWarrantRequest request, {
    required String idempotencyKey,
  }) {
    return apiClient.request<CreatedWarrantResult>(
      '/warrants',
      method: 'POST',
      data: request.toJson(),
      idempotencyKey: idempotencyKey,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for POST /warrants.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<CreatedWarrantResult>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is Map) {
              return CreatedWarrantResult.fromJson(
                Map<String, dynamic>.from(data),
              );
            }
            return const CreatedWarrantResult();
          },
        );
        return envelope.data;
      },
    );
  }

  static List<T> _parseSuggestionList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) itemParser,
  ) {
    if (raw is! Map) {
      throw const FormatException('Missing SuccessEnvelope map for suggestions.');
    }
    final envelope = SuccessEnvelope.fromJson<List<T>>(
      Map<String, dynamic>.from(raw),
      (data) {
        if (data is List) {
          return data
              .whereType<Map>()
              .map((m) => itemParser(Map<String, dynamic>.from(m)))
              .toList(growable: false);
        }
        if (data is Map) {
          return PaginatedListData.fromJson<T>(
            Map<String, dynamic>.from(data),
            itemParser,
          ).items;
        }
        return <T>[];
      },
    );
    return envelope.data;
  }
}
