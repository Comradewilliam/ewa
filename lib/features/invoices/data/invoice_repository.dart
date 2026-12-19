import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/invoice_models.dart';

/// Repository contract for `GET /api/v1/invoices` and `POST /api/v1/invoices`.
abstract class InvoiceRepository {
  Future<PaginatedListData<InvoiceSummary>> listInvoices({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });

  Future<CreatedInvoiceResult> createInvoice(
    CreateInvoiceRequest request, {
    required String idempotencyKey,
  });
}

/// Official API implementation backed by [ApiClient], [SuccessEnvelope], and
/// [PaginatedListData].
class ApiInvoiceRepository implements InvoiceRepository {
  ApiInvoiceRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<PaginatedListData<InvoiceSummary>> listInvoices({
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

    return apiClient.request<PaginatedListData<InvoiceSummary>>(
      '/invoices',
      method: 'GET',
      queryParameters: queryParameters,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /invoices.',
          );
        }
        final envelope =
            SuccessEnvelope.fromJson<PaginatedListData<InvoiceSummary>>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing ListData object in /invoices response.',
              );
            }
            return PaginatedListData.fromJson<InvoiceSummary>(
              Map<String, dynamic>.from(data),
              InvoiceSummary.fromJson,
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
  Future<CreatedInvoiceResult> createInvoice(
    CreateInvoiceRequest request, {
    required String idempotencyKey,
  }) {
    return apiClient.request<CreatedInvoiceResult>(
      '/invoices',
      method: 'POST',
      data: request.toJson(),
      idempotencyKey: idempotencyKey,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for POST /invoices.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<CreatedInvoiceResult>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is Map) {
              return CreatedInvoiceResult.fromJson(
                Map<String, dynamic>.from(data),
              );
            }
            return const CreatedInvoiceResult();
          },
        );
        return envelope.data;
      },
    );
  }
}
