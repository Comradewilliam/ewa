/// Metadata included on every documented `/api/v1` response envelope.
class ResponseMeta {
  const ResponseMeta({
    required this.requestId,
    this.serverTime,
  });

  final String requestId;
  final DateTime? serverTime;

  factory ResponseMeta.fromJson(Map<String, dynamic> json) {
    final rawTime = json['server_time'];
    return ResponseMeta(
      requestId: (json['request_id'] ?? '').toString(),
      serverTime: rawTime is String && rawTime.isNotEmpty
          ? DateTime.tryParse(rawTime)
          : null,
    );
  }
}

/// Documented `ApiError` structure inside `{ success: false, error, meta }`.
class ApiError {
  const ApiError({
    required this.code,
    required this.message,
    this.fields = const <String, List<String>>{},
  });

  final String code;
  final String message;
  final Map<String, List<String>> fields;

  factory ApiError.fromJson(Map<String, dynamic> json) {
    final rawFields = json['fields'];
    final parsedFields = <String, List<String>>{};
    if (rawFields is Map) {
      for (final entry in rawFields.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is List) {
          parsedFields[key] = value.map((item) => item.toString()).toList();
        } else if (value != null) {
          parsedFields[key] = <String>[value.toString()];
        }
      }
    }

    return ApiError(
      code: (json['code'] ?? 'unknown_error').toString(),
      message: (json['message'] ?? 'An error occurred.').toString(),
      fields: parsedFields,
    );
  }
}

/// Standard `/api/v1` success wrapper: `{ success: true, data, meta }`.
class SuccessEnvelope<T> {
  const SuccessEnvelope({
    required this.data,
    required this.meta,
  });

  final T data;
  final ResponseMeta meta;

  static SuccessEnvelope<T> fromJson<T>(
    Map<String, dynamic> json,
    T Function(Object? rawData) parser,
  ) {
    if (json['success'] != true) {
      throw const FormatException('Expected success=true in SuccessEnvelope');
    }
    final rawMeta = json['meta'];
    final metaMap = rawMeta is Map<String, dynamic>
        ? rawMeta
        : <String, dynamic>{};

    return SuccessEnvelope<T>(
      data: parser(json['data']),
      meta: ResponseMeta.fromJson(metaMap),
    );
  }
}

/// Standard `/api/v1` error wrapper: `{ success: false, error, meta }`.
class ErrorEnvelope {
  const ErrorEnvelope({
    required this.error,
    required this.meta,
  });

  final ApiError error;
  final ResponseMeta meta;

  static ErrorEnvelope? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    if (map['success'] != false) return null;
    final rawError = map['error'];
    if (rawError is! Map) return null;
    final rawMeta = map['meta'];
    final metaMap =
        rawMeta is Map ? Map<String, dynamic>.from(rawMeta) : <String, dynamic>{};
    return ErrorEnvelope(
      error: ApiError.fromJson(Map<String, dynamic>.from(rawError)),
      meta: ResponseMeta.fromJson(metaMap),
    );
  }
}

/// Documented `Pagination` schema inside `ListData`.
class PaginationMeta {
  const PaginationMeta({
    required this.page,
    required this.perPage,
    required this.total,
    required this.totalPages,
  });

  final int page;
  final int perPage;
  final int total;
  final int totalPages;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: _asInt(json['page'], fallback: 1),
      perPage: _asInt(json['per_page'], fallback: 20),
      total: _asInt(json['total'], fallback: 0),
      totalPages: _asInt(json['total_pages'], fallback: 0),
    );
  }

  static int _asInt(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

/// Documented `ListData` schema: `{ items: [...], pagination: {...} }`.
class PaginatedListData<T> {
  const PaginatedListData({
    required this.items,
    required this.pagination,
  });

  final List<T> items;
  final PaginationMeta pagination;

  static PaginatedListData<T> fromJson<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> itemJson) itemParser,
  ) {
    final rawItems = json['items'];
    final parsedItems = <T>[];
    if (rawItems is List) {
      for (final rawItem in rawItems) {
        if (rawItem is Map) {
          parsedItems.add(itemParser(Map<String, dynamic>.from(rawItem)));
        }
      }
    }

    final rawPagination = json['pagination'];
    final paginationMap = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : <String, dynamic>{};

    return PaginatedListData<T>(
      items: parsedItems,
      pagination: PaginationMeta.fromJson(paginationMap),
    );
  }
}

/// Documented `Health` schema returned by `GET /api/v1/health`.
class HealthData {
  const HealthData({
    required this.service,
    required this.version,
    required this.database,
  });

  final String service;
  final String version;
  final String database;

  bool get isDatabaseReachable => database.toLowerCase() == 'reachable';

  factory HealthData.fromJson(Map<String, dynamic> json) {
    return HealthData(
      service: (json['service'] ?? '').toString(),
      version: (json['version'] ?? '').toString(),
      database: (json['database'] ?? '').toString(),
    );
  }
}
