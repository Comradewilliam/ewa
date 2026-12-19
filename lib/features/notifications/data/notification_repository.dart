import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/notification_models.dart';

/// Repository contract for `GET /api/v1/notifications` and
/// `POST /api/v1/devices/push-token`.
abstract class NotificationRepository {
  Future<PaginatedListData<AppNotificationSummary>> listNotifications({
    int page = 1,
    int perPage = 20,
    String? search,
    String? cursor,
  });

  Future<PushTokenRegistrationResult> registerPushToken({
    required String token,
    bool enabled = true,
  });
}

/// Official API implementation backed by [ApiClient] and [SuccessEnvelope].
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<PaginatedListData<AppNotificationSummary>> listNotifications({
    int page = 1,
    int perPage = 20,
    String? search,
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
    };

    return apiClient.request<PaginatedListData<AppNotificationSummary>>(
      '/notifications',
      method: 'GET',
      queryParameters: queryParameters,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /notifications.',
          );
        }
        final envelope =
            SuccessEnvelope.fromJson<PaginatedListData<AppNotificationSummary>>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing ListData object in /notifications response.',
              );
            }
            return PaginatedListData.fromJson<AppNotificationSummary>(
              Map<String, dynamic>.from(data),
              AppNotificationSummary.fromJson,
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
  Future<PushTokenRegistrationResult> registerPushToken({
    required String token,
    bool enabled = true,
  }) {
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) {
      throw const ValidationException(
        message: 'Push token must not be empty.',
        code: 'invalid_push_token',
      );
    }
    final request = PushTokenRegistrationRequest(
      token: cleanToken,
      enabled: enabled,
    );
    return apiClient.request<PushTokenRegistrationResult>(
      '/devices/push-token',
      method: 'POST',
      data: request.toJson(),
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for POST /devices/push-token.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<PushTokenRegistrationResult>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is Map) {
              return PushTokenRegistrationResult.fromJson(
                Map<String, dynamic>.from(data),
              );
            }
            return const PushTokenRegistrationResult(registered: true);
          },
        );
        return envelope.data;
      },
    );
  }
}
