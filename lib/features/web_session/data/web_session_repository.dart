import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoint_policy.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/web_session_models.dart';

/// Repository contract for `POST /api/v1/auth/web-session`.
abstract class WebSessionRepository {
  Future<WebSessionHandoffData> createWebSession({
    required String module,
    String? resource,
  });
}

/// Hardened API implementation for `POST /api/v1/auth/web-session`.
///
/// Safeguards:
/// - Rejects any module outside the 40 official OpenAPI enum keys.
/// - Requires a canonical UUID `resource` when `module == 'view-warrant'`.
/// - Pins the returned URL strictly to `https://ewarrant.co.tz/mobile-auth.php?code=...`.
/// - Never caches, persists, or logs the returned URL or one-time `code`.
/// - Relies on [EndpointPolicy] (`retryAfterAuthRefresh: false`) so `POST`
///   never auto-replays silently.
class ApiWebSessionRepository implements WebSessionRepository {
  ApiWebSessionRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<WebSessionHandoffData> createWebSession({
    required String module,
    String? resource,
  }) async {
    final normalizedModule = module.trim();
    if (!WebSessionCatalog.officialModuleKeys.contains(normalizedModule)) {
      throw ValidationException(
        message: 'Unsupported web-session module requested: $normalizedModule',
        code: 'invalid_web_session_module',
      );
    }

    final cleanResource = resource?.trim();
    if (normalizedModule == 'view-warrant') {
      if (cleanResource == null || !EndpointPolicy.isValidUuid(cleanResource)) {
        throw const ValidationException(
          message:
              'A valid warrant UUID resource is required to open view-warrant.',
          code: 'invalid_web_session_resource',
        );
      }
    }

    final payload = <String, Object?>{
      'module': normalizedModule,
      if (normalizedModule == 'view-warrant' && cleanResource != null)
        'resource': cleanResource,
    };

    return apiClient.request<WebSessionHandoffData>(
      '/auth/web-session',
      method: 'POST',
      data: payload,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for /auth/web-session.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<WebSessionHandoffData>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing data object in /auth/web-session response.',
              );
            }
            final dataMap = Map<String, dynamic>.from(data);
            final validatedUri = WebSessionUrlValidator.validateAndParse(
              dataMap['url']?.toString(),
            );
            final expiresIn = _parseExpiresIn(dataMap['expires_in']);
            return WebSessionHandoffData(
              validatedUri: validatedUri,
              expiresInSeconds: expiresIn,
            );
          },
        );
        return envelope.data;
      },
    );
  }

  static int _parseExpiresIn(Object? raw) {
    if (raw is int && raw > 0) return raw;
    if (raw is num && raw > 0) return raw.toInt();
    if (raw is String) {
      final parsed = int.tryParse(raw.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return 120;
  }
}
