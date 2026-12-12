/// Typed application exceptions mapped from network, API, and storage failures.
sealed class AppException implements Exception {
  const AppException({
    required this.message,
    this.code,
    this.requestId,
    this.statusCode,
  });

  final String message;
  final String? code;
  final String? requestId;
  final int? statusCode;

  @override
  String toString() =>
      '$runtimeType(statusCode: $statusCode, code: $code, message: $message)';
}

/// Request exceeded configured connect, send, or receive timeout.
final class NetworkTimeoutException extends AppException {
  const NetworkTimeoutException({
    super.message = 'The request timed out. Check your connection and retry.',
    super.code = 'network_timeout',
    super.requestId,
  });
}

/// Device could not reach the eWarrant API (DNS failure, socket drop, offline).
final class BackendUnreachableException extends AppException {
  const BackendUnreachableException({
    super.message =
        'Unable to reach the eWarrant server. Verify internet access and try again.',
    super.code = 'backend_unreachable',
    super.requestId,
  });
}

/// HTTP 401 — missing, invalid, expired, or revoked authentication.
final class UnauthorizedException extends AppException {
  const UnauthorizedException({
    super.message = 'Authentication is invalid or expired. Please sign in again.',
    super.code = 'unauthorized',
    super.requestId,
    super.statusCode = 401,
  });
}

/// HTTP 403 — authenticated user lacks permission, store scope, or entitlement.
///
/// Do not assume a sub-reason unless the backend returns a distinct [code].
final class ForbiddenException extends AppException {
  const ForbiddenException({
    super.message = 'You do not have permission to perform this action.',
    super.code = 'forbidden',
    super.requestId,
    super.statusCode = 403,
  });
}

/// HTTP 422 / 400 — field or request validation failure.
final class ValidationException extends AppException {
  const ValidationException({
    required super.message,
    this.fields = const <String, List<String>>{},
    super.code = 'validation_failed',
    super.requestId,
    super.statusCode = 422,
  });

  final Map<String, List<String>> fields;
}

/// HTTP 409 — Idempotency-Key reused with a different request payload.
final class IdempotencyConflictException extends AppException {
  const IdempotencyConflictException({
    super.message =
        'Duplicate request key conflicted with different request data.',
    super.code = 'idempotency_conflict',
    super.requestId,
    super.statusCode = 409,
  });
}

/// HTTP 429 — rate limit exceeded, optionally carrying Retry-After seconds.
final class RateLimitedException extends AppException {
  const RateLimitedException({
    super.message = 'Too many requests. Please wait before trying again.',
    this.retryAfterSeconds,
    super.code = 'rate_limited',
    super.requestId,
    super.statusCode = 429,
  });

  final int? retryAfterSeconds;
}

/// HTTP 5xx or unexpected non-2xx server response.
final class ServerException extends AppException {
  const ServerException({
    super.message = 'A server error occurred while processing the request.',
    super.code = 'server_error',
    super.requestId,
    super.statusCode,
  });
}

/// Request cancelled intentionally (for example via CancelToken on navigation).
final class CancelledException extends AppException {
  const CancelledException({
    super.message = 'Request was cancelled.',
    super.code = 'request_cancelled',
  });
}

/// Secure storage read/write failure.
final class StorageException extends AppException {
  const StorageException({
    super.message = 'Failed to access secure local credential storage.',
    super.code = 'storage_error',
  });
}

/// Environment/configuration error (e.g. missing staging URL).
final class ConfigurationException extends AppException {
  const ConfigurationException({
    required super.message,
    super.code = 'configuration_error',
  });
}
