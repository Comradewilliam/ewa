import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/errors/error_mapper.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/shared/models/api_envelopes.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryStorage implements SecureStorageService {
  TokenData? tokens;

  @override
  Future<void> clearTokens() async => tokens = null;

  @override
  Future<TokenData?> readTokens() async => tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData next) async => tokens = next;
}

class _StubHttpAdapter implements HttpClientAdapter {
  _StubHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

void main() {
  group('OpenAPI Schema Parsing', () {
    test('parses SuccessEnvelope<HealthData>', () {
      final json = <String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'service': 'ewarrant-mobile-api',
          'version': 'v1',
          'database': 'reachable',
        },
        'meta': <String, dynamic>{
          'request_id': '0123456789abcdef0123456789abcdef',
          'server_time': '2026-12-11T14:00:00Z',
        },
      };

      final envelope = SuccessEnvelope.fromJson<HealthData>(
        json,
        (raw) => HealthData.fromJson(Map<String, dynamic>.from(raw! as Map)),
      );

      expect(envelope.data.service, 'ewarrant-mobile-api');
      expect(envelope.data.version, 'v1');
      expect(envelope.data.isDatabaseReachable, isTrue);
      expect(envelope.meta.requestId, '0123456789abcdef0123456789abcdef');
    });

    test('parses ErrorEnvelope and PaginatedListData', () {
      final err = ErrorEnvelope.tryParse(<String, dynamic>{
        'success': false,
        'error': <String, dynamic>{
          'code': 'validation_failed',
          'message': 'Validation failed',
          'fields': <String, dynamic>{
            'phone': <String>['Phone is required'],
          },
        },
        'meta': <String, dynamic>{
          'request_id': 'abcdef0123456789abcdef0123456789',
        },
      });

      expect(err, isNotNull);
      expect(err!.error.code, 'validation_failed');
      expect(err.error.fields['phone'], contains('Phone is required'));

      final list = PaginatedListData.fromJson<Map<String, dynamic>>(
        <String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'id': 1, 'name': 'Item 1'},
          ],
          'pagination': <String, dynamic>{
            'page': 1,
            'per_page': 20,
            'total': 1,
            'total_pages': 1,
          },
        },
        (item) => item,
      );

      expect(list.items.length, 1);
      expect(list.pagination.total, 1);
      expect(list.pagination.perPage, 20);
    });

    test('parses AuthData (TokenData + Context)', () {
      final auth = AuthData.fromJson(<String, dynamic>{
        'access_token': 'tok-access',
        'refresh_token': 'tok-refresh',
        'expires_at': '2026-12-11T15:00:00Z',
        'user': <String, dynamic>{'id': 9, 'role': 'business_owner'},
        'business': <String, dynamic>{'id': 341},
        'permissions': <String>['create_warrant', 'view_warrants'],
        'stores': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'name': 'Main'},
        ],
        'active_store_id': 1,
      });

      expect(auth.tokens.accessToken, 'tok-access');
      expect(auth.tokens.refreshToken, 'tok-refresh');
      expect(auth.context.permissions, contains('create_warrant'));
      expect(auth.context.stores.single.name, 'Main');
      expect(auth.context.activeStoreId, 1);
    });
  });

  group('ErrorMapper & Logging Redaction', () {
    test('maps HTTP 401, 403, 409, 422, 429, and timeouts cleanly', () {
      Response<dynamic> makeResp(
        int status,
        String code, {
        Map<String, List<String>>? headers,
      }) {
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: status,
          headers: Headers.fromMap(headers ?? <String, List<String>>{}),
          data: <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': code,
              'message': 'Err $code',
              'fields': <String, dynamic>{
                'phone': <String>['Invalid phone'],
              },
            },
            'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
          },
        );
      }

      expect(ErrorMapper.fromResponse(makeResp(401, 'unauth')), isA<UnauthorizedException>());
      expect(ErrorMapper.fromResponse(makeResp(403, 'forbidden')), isA<ForbiddenException>());
      expect(ErrorMapper.fromResponse(makeResp(409, 'conflict')), isA<IdempotencyConflictException>());

      final val = ErrorMapper.fromResponse(makeResp(422, 'validation_failed'));
      expect(val, isA<ValidationException>());
      expect((val as ValidationException).fields['phone'], contains('Invalid phone'));

      final rate = ErrorMapper.fromResponse(
        makeResp(
          429,
          'rate_limited',
          headers: <String, List<String>>{'retry-after': <String>['30']},
        ),
      );
      expect(rate, isA<RateLimitedException>());
      expect((rate as RateLimitedException).retryAfterSeconds, 30);

      final timeout = ErrorMapper.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      expect(timeout, isA<NetworkTimeoutException>());
    });

    test('AppLogger redacts bearer tokens, secrets, and phone numbers', () {
      final redacted = AppLogger.redact(
        'Authorization: Bearer abc.def.ghi access_token=secret123 phone=255712345678',
      );
      expect(redacted, isNot(contains('abc.def.ghi')));
      expect(redacted, isNot(contains('secret123')));
      expect(redacted, isNot(contains('255712345678')));
      expect(redacted, contains('[REDACTED]'));
      expect(redacted, contains('[REDACTED_PHONE]'));
    });
  });

  group('ApiClient & AuthTokenRefresher', () {
    test('attaches Bearer, X-Request-Id, Idempotency-Key and never auto-retries POST', () async {
      final storage = _InMemoryStorage()
        ..tokens = TokenData(
          accessToken: 'acc-1',
          refreshToken: 'ref-1',
          expiresAt: DateTime.utc(2026, 12, 11, 16),
        );

      var callCount = 0;
      late RequestOptions capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'https://staging.invalid/api/v1'));
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        callCount++;
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': 'server_error',
              'message': 'Fail once',
            },
            'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
          }),
          500,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      )..markActiveSessionForTest(storage.tokens!);

      final client = ApiClient(
        config: const AppConfig(
          environment: AppEnvironment.staging,
          apiBaseUrl: 'https://staging.invalid/api/v1',
          appVariant: 'ewarrant',
          connectTimeout: Duration(seconds: 5),
          receiveTimeout: Duration(seconds: 5),
          sendTimeout: Duration(seconds: 5),
          enableDebugLogging: false,
        ),
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: dio,
      );

      final idempotencyKey = IdempotencyKeyGenerator().generateUuidV4();
      await expectLater(
        () => client.request<void>(
          '/warrants',
          method: 'POST',
          data: <String, dynamic>{'sample': true},
          idempotencyKey: idempotencyKey,
          parser: (_) {},
        ),
        throwsA(isA<ServerException>()),
      );

      expect(callCount, 1);
      expect(capturedOptions.headers['Authorization'], 'Bearer acc-1');
      expect(capturedOptions.headers['X-App-Variant'], isNull);
      expect(capturedOptions.headers['X-Request-Id'], isNotNull);
      expect(capturedOptions.headers['Idempotency-Key'], idempotencyKey);
    });

    test('serializes concurrent refresh token rotation calls', () async {
      final storage = _InMemoryStorage()
        ..tokens = TokenData(
          accessToken: 'old-acc',
          refreshToken: 'old-ref',
          expiresAt: DateTime.utc(2026, 12, 11, 14),
        );

      var refreshExecutions = 0;
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (refreshToken) async {
          refreshExecutions++;
          expect(refreshToken, 'old-ref');
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return TokenData(
            accessToken: 'new-acc',
            refreshToken: 'new-ref',
            expiresAt: DateTime.utc(2026, 12, 11, 15),
          );
        },
      )..markActiveSessionForTest(storage.tokens!);

      final results = await Future.wait<TokenData>([
        refresher.refreshSerialized(),
        refresher.refreshSerialized(),
        refresher.refreshSerialized(),
      ]);

      expect(refreshExecutions, 1);
      expect(results.every((t) => t.accessToken == 'new-acc'), isTrue);
      expect((await storage.readTokens())?.refreshToken, 'new-ref');
    });
  });
}
