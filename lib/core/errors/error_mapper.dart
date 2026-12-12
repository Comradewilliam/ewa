import 'package:dio/dio.dart';

import '../../shared/models/api_envelopes.dart';
import 'app_exception.dart';

/// Maps [DioException] and HTTP responses into typed [AppException] failures.
class ErrorMapper {
  const ErrorMapper._();

  static AppException fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const NetworkTimeoutException();

      case DioExceptionType.cancel:
        return const CancelledException();

      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
        return const BackendUnreachableException();

      case DioExceptionType.badResponse:
        return fromResponse(error.response);

      case DioExceptionType.unknown:
        if (error.error is FormatException || error.error is TypeError) {
          return const ServerException(
            message: 'Received malformed or incompatible JSON from the server.',
            code: 'invalid_response',
          );
        }
        return const BackendUnreachableException();
    }
  }

  static AppException fromResponse(Response<dynamic>? response) {
    if (response == null) {
      return const BackendUnreachableException();
    }

    final statusCode = response.statusCode;
    final envelope = ErrorEnvelope.tryParse(response.data);
    final code = envelope?.error.code;
    final message = envelope?.error.message;
    final requestId = envelope?.meta.requestId;
    final fields = envelope?.error.fields ?? const <String, List<String>>{};

    switch (statusCode) {
      case 401:
        return UnauthorizedException(
          message: message ??
              'Authentication is invalid or expired. Please sign in again.',
          code: code ?? 'unauthorized',
          requestId: requestId,
        );
      case 403:
        return ForbiddenException(
          message: message ?? 'You do not have permission to perform this action.',
          code: code ?? 'forbidden',
          requestId: requestId,
        );
      case 409:
        return IdempotencyConflictException(
          message: message ??
              'Duplicate request key conflicted with different request data.',
          code: code ?? 'idempotency_conflict',
          requestId: requestId,
        );
      case 400:
      case 422:
        return ValidationException(
          message: message ?? 'Please check the submitted fields.',
          fields: fields,
          code: code ?? 'validation_failed',
          requestId: requestId,
          statusCode: statusCode,
        );
      case 429:
        final retryHeader = response.headers.value('retry-after');
        return RateLimitedException(
          message: message ?? 'Too many requests. Please wait before retrying.',
          retryAfterSeconds: int.tryParse(retryHeader ?? ''),
          code: code ?? 'rate_limited',
          requestId: requestId,
        );
      default:
        return ServerException(
          message: message ?? 'Server returned an unexpected error.',
          code: code ?? 'server_error',
          requestId: requestId,
          statusCode: statusCode,
        );
    }
  }
}
