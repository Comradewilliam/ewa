import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/app/app.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/connectivity_monitor.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/routing/app_router.dart';
import 'package:ewarrant_mobile/core/routing/app_routes.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/data/auth_repository.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _TrackingStorage implements SecureStorageService, DeviceIdentityStorage {
  TokenData? tokens;
  bool throwOnClear = false;
  int clearCalls = 0;

  @override
  Future<TokenData?> readTokens() async => tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData next) async => tokens = next;

  @override
  Future<void> clearTokens() async {
    clearCalls++;
    if (throwOnClear) {
      throw const StorageException(message: 'Keystore delete failed');
    }
    tokens = null;
  }

  @override
  Future<String?> getOrCreateDeviceId() async => 'device-uuid-006a';
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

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

ResponseBody _jsonResponse(
  int statusCode,
  Map<String, dynamic> body, {
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...?headers,
    },
  );
}

AppConfig _prodConfig() {
  return const AppConfig(
    environment: AppEnvironment.production,
    apiBaseUrl: 'https://ewarrant.co.tz/api/v1',
    appVariant: 'ewarrant',
    connectTimeout: Duration(seconds: 5),
    receiveTimeout: Duration(seconds: 5),
    sendTimeout: Duration(seconds: 5),
    enableDebugLogging: true,
  );
}

Dio _stubDio(
  AppConfig config,
  Future<ResponseBody> Function(RequestOptions options) handler,
) {
  return Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.sendTimeout,
      followRedirects: false,
      maxRedirects: 0,
      headers: const <String, Object?>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  )..httpClientAdapter = _StubAdapter(handler);
}

Map<String, dynamic> _authEnvelope({
  required String access,
  required String refresh,
  required Map<String, dynamic> user,
  List<String> permissions = const <String>[],
  List<Map<String, dynamic>> stores = const <Map<String, dynamic>>[],
  int? activeStoreId,
}) {
  return <String, dynamic>{
    'success': true,
    'data': <String, dynamic>{
      'access_token': access,
      'refresh_token': refresh,
      'expires_at': '2026-12-13T12:00:00Z',
      'user': user,
      'business': <String, dynamic>{'id': 341, 'name': 'Test Electronics'},
      'permissions': permissions,
      'stores': stores,
      'active_store_id': activeStoreId,
    },
    'meta': <String, dynamic>{
      'request_id': '0123456789abcdef0123456789abcdef',
      'server_time': '2026-12-13T01:00:00Z',
    },
  };
}

void main() {
  group('Task 006A — Production Auth Integration & Logout Security', () {
    test(
      'AppConfig defaults to documented Production /api/v1 URL while preserving staging isolation',
      () {
        final config = AppConfig.fromEnvironment();
        expect(config.environment, AppEnvironment.production);
        expect(config.apiBaseUrl, 'https://ewarrant.co.tz/api/v1');
      },
    );

    test(
      'login parses Owner and Cashier responses, sends X-App-Variant without Authorization, and persists tokens securely',
      () async {
        final config = _prodConfig();
        final storage = _TrackingStorage();
        late Map<String, dynamic> capturedLoginPayload;
        late Map<String, dynamic> capturedLoginHeaders;

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _stubDio(config, (options) async {
            if (options.path == '/context') {
              expect(options.method, 'GET');
              expect(options.headers['Authorization'], 'Bearer prod-acc-owner');
              return _jsonResponse(
                200,
                _authEnvelope(
                  access: 'prod-acc-owner',
                  refresh: 'prod-ref-owner',
                  user: <String, dynamic>{
                    'id': 11,
                    'name': 'Amina Owner',
                    'role': 'business_owner',
                  },
                  permissions: <String>['view_warrants', 'manage_cashiers'],
                  stores: <Map<String, dynamic>>[
                    <String, dynamic>{'id': 1, 'name': 'Main Shop'},
                  ],
                  activeStoreId: null,
                ),
              );
            }
            expect(options.method, 'POST');
            expect(options.path, '/auth/login');
            capturedLoginPayload =
                Map<String, dynamic>.from(options.data as Map);
            capturedLoginHeaders = Map<String, dynamic>.from(options.headers);
            return _jsonResponse(
              200,
              _authEnvelope(
                access: 'prod-acc-owner',
                refresh: 'prod-ref-owner',
                user: <String, dynamic>{
                  'id': 11,
                  'name': 'Amina Owner',
                  'role': 'business_owner',
                },
                permissions: <String>['view_warrants', 'manage_cashiers'],
                stores: <Map<String, dynamic>>[
                  <String, dynamic>{'id': 1, 'name': 'Main Shop'},
                ],
                activeStoreId: null,
              ),
            );
          }),
        );

        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await container.read(authControllerProvider.notifier).submitLoginAttempt(
              phone: ' 255712345678 ',
              password: 'my-secret-password',
            );

        expect(capturedLoginPayload['phone'], '255712345678');
        expect(capturedLoginPayload['password'], 'my-secret-password');
        expect(capturedLoginPayload['device_id'], 'device-uuid-006a');
        expect(capturedLoginPayload['app_version'], '1.0.1');
        expect(capturedLoginHeaders['X-App-Variant'], 'ewarrant');
        expect(
          capturedLoginHeaders.keys.map((k) => k.toLowerCase()),
          isNot(contains('authorization')),
        );

        final authState = container.read(authControllerProvider);
        expect(authState.isAuthenticated, isTrue);
        expect(authState.isMockSession, isFalse);
        expect(authState.role, FoundationUserRole.businessOwner);
        expect(authState.context?.permissions, ['view_warrants', 'manage_cashiers']);
        expect(storage.tokens?.accessToken, 'prod-acc-owner');
        expect(storage.tokens?.refreshToken, 'prod-ref-owner');
        expect(refresher.hasActiveSession, isTrue);
      },
    );

    test('prevents duplicate concurrent login submissions while in flight', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      final loginEntered = Completer<void>();
      final releaseLogin = Completer<ResponseBody>();
      var loginCalls = 0;

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) {
          if (options.path == '/context') {
            return Future<ResponseBody>.value(
              _jsonResponse(
                200,
                _authEnvelope(
                  access: 'acc-1',
                  refresh: 'ref-1',
                  user: <String, dynamic>{'id': 2, 'role': 'cashier'},
                ),
              ),
            );
          }
          loginCalls++;
          if (!loginEntered.isCompleted) loginEntered.complete();
          return releaseLogin.future;
        }),
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      final f1 = container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'secret123',
          );
      await loginEntered.future;

      final f2 = container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'secret123',
          );
      releaseLogin.complete(
        _jsonResponse(
          200,
          _authEnvelope(
            access: 'acc-1',
            refresh: 'ref-1',
            user: <String, dynamic>{'id': 2, 'role': 'cashier'},
          ),
        ),
      );
      await Future.wait([f1, f2]);

      expect(loginCalls, 1);
      expect(container.read(authControllerProvider).role, FoundationUserRole.cashier);
    });

    test('handles 401 invalid credentials, 422 validation fields, and 429 rate limits on login', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      late int statusToReturn;
      late Map<String, dynamic> bodyToReturn;
      Map<String, List<String>>? headersToReturn;

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (_) async {
          return _jsonResponse(statusToReturn, bodyToReturn, headers: headersToReturn);
        }),
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      // 422 validation with field error.
      statusToReturn = 422;
      bodyToReturn = <String, dynamic>{
        'success': false,
        'error': <String, dynamic>{
          'code': 'validation_failed',
          'message': 'Validation failed',
          'fields': <String, dynamic>{
            'phone': <String>['Enter a valid Tanzania phone number.'],
          },
        },
        'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
      };
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '123',
            password: 'password123',
          );
      var state = container.read(authControllerProvider);
      expect(state.failureKind, AuthFailureKind.validation);
      expect(state.errorMessage, contains('Tanzania phone number'));
      expect(storage.tokens, isNull);

      // 429 rate limited.
      statusToReturn = 429;
      headersToReturn = <String, List<String>>{'retry-after': <String>['30']};
      bodyToReturn = <String, dynamic>{
        'success': false,
        'error': <String, dynamic>{
          'code': 'rate_limited',
          'message': 'Too many attempts.',
        },
        'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
      };
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );
      state = container.read(authControllerProvider);
      expect(state.failureKind, AuthFailureKind.networkRecoverable);
      expect(state.errorMessage, contains('30 seconds'));
      expect(storage.tokens, isNull);
    });

    test('incomplete or unrecognized backend role context fails safe without granting shell access', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (_) async {
          return _jsonResponse(
            200,
            _authEnvelope(
              access: 'acc-unknown',
              refresh: 'ref-unknown',
              user: <String, dynamic>{'id': 99, 'name': 'Unmapped'},
            ),
          );
        }),
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );

      final authState = container.read(authControllerProvider);
      expect(authState.isAuthenticated, isFalse);
      expect(authState.status, AuthStatus.error);
      expect(authState.failureKind, AuthFailureKind.configuration);
      expect(storage.tokens, isNull);
      expect(refresher.isSessionInvalidated, isTrue);
    });

    test('refreshSessionContext supports read-only /me verification and clears session if 401', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      var return401OnMe = false;

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw const UnauthorizedException(code: 'refresh_revoked'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/auth/login') {
            return _jsonResponse(
              200,
              _authEnvelope(
                access: 'acc-live',
                refresh: 'ref-live',
                user: <String, dynamic>{'id': 1, 'role': 'owner'},
                permissions: <String>['view_warrants'],
              ),
            );
          }
          if (options.path == '/me') {
            expect(options.headers['Authorization'], 'Bearer acc-live');
            if (return401OnMe) {
              return _jsonResponse(401, <String, dynamic>{
                'success': false,
                'error': <String, dynamic>{'code': 'unauth', 'message': 'Expired'},
                'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
              });
            }
            return _jsonResponse(
              200,
              _authEnvelope(
                access: 'acc-live',
                refresh: 'ref-live',
                user: <String, dynamic>{'id': 1, 'role': 'owner'},
                permissions: <String>['view_warrants', 'create_warrant'],
              ),
            );
          }
          return _jsonResponse(404, <String, dynamic>{});
        }),
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );
      expect(container.read(authControllerProvider).role, FoundationUserRole.businessOwner);

      final meCtx = await container
          .read(authControllerProvider.notifier)
          .refreshSessionContext(useMeEndpoint: true);
      expect(meCtx?.permissions, ['view_warrants', 'create_warrant']);
      expect(
        container.read(authControllerProvider).context?.permissions,
        ['view_warrants', 'create_warrant'],
      );

      return401OnMe = true;
      await container
          .read(authControllerProvider.notifier)
          .refreshSessionContext(useMeEndpoint: true);
      expect(container.read(authControllerProvider).isAuthenticated, isFalse);
      expect(storage.tokens, isNull);
    });

    test('remote logout runs via isolated executor after local invalidation, handles network/storage failures, and never overwrites a newer login', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      final remoteLogoutGate = Completer<void>();
      var failRemoteLogout = false;
      final remoteTokensSeen = <String>[];

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/auth/login') {
            return _jsonResponse(
              200,
              _authEnvelope(
                access: 'acc-session-${remoteTokensSeen.length + 1}',
                refresh: 'ref-session-${remoteTokensSeen.length + 1}',
                user: <String, dynamic>{'id': 3, 'role': 'cashier'},
              ),
            );
          }
          return _jsonResponse(404, <String, dynamic>{});
        }),
      );

      final logoutDio = _stubDio(config, (options) async {
        expect(options.method, 'POST');
        expect(options.path, '/auth/logout');
        expect(options.followRedirects, isFalse);
        expect(options.maxRedirects, 0);
        expect(options.headers.containsKey('X-App-Variant'), isFalse);
        expect(options.headers.containsKey('Idempotency-Key'), isFalse);
        remoteTokensSeen.add(options.headers['Authorization']! as String);

        // Local session invalidation MUST already have occurred BEFORE remote network runs!
        expect(refresher.isSessionInvalidated, isTrue);

        if (!remoteLogoutGate.isCompleted) {
          await remoteLogoutGate.future;
        }
        if (failRemoteLogout) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return _jsonResponse(200, <String, dynamic>{'success': true});
      });

      final logoutExecutor = DioAuthLogoutExecutor(
        config: config,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        dioOverride: logoutDio,
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
          authRemoteLogoutExecutorProvider.overrideWithValue(logoutExecutor.call),
        ],
      );
      addTearDown(container.dispose);

      // 1. Login then offline remote logout -> local session stays unauthenticated.
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );
      failRemoteLogout = true;
      remoteLogoutGate.complete();
      await container.read(authControllerProvider.notifier).logout();

      expect(remoteTokensSeen.last, 'Bearer acc-session-1');
      expect(container.read(authControllerProvider).status, AuthStatus.unauthenticated);
      expect(storage.tokens, isNull);
      expect(refresher.isSessionInvalidated, isTrue);

      // 2. Storage clear failure during logout + remote revocation: UI unauthenticated (storage error), stale tokens blocked.
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );
      storage.throwOnClear = true;
      failRemoteLogout = false;
      await container.read(authControllerProvider.notifier).logout();

      expect(remoteTokensSeen.last, 'Bearer acc-session-2');
      expect(container.read(authControllerProvider).isAuthenticated, isFalse);
      expect(container.read(authControllerProvider).failureKind, AuthFailureKind.storage);
      expect(refresher.isSessionInvalidated, isTrue);
      await expectLater(
        () => client.request<void>('/me', method: 'GET', parser: (_) {}),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('delayed remote logout completion never overwrites a newer authenticated login', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      final remoteLogoutEntered = Completer<void>();
      final releaseRemoteLogout = Completer<void>();
      var loginSeq = 0;

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/context') {
            return _jsonResponse(
              200,
              _authEnvelope(
                access: 'acc-$loginSeq',
                refresh: 'ref-$loginSeq',
                user: <String, dynamic>{
                  'id': loginSeq,
                  'role': loginSeq == 1 ? 'cashier' : 'business_owner',
                },
              ),
            );
          }
          loginSeq++;
          return _jsonResponse(
            200,
            _authEnvelope(
              access: 'acc-$loginSeq',
              refresh: 'ref-$loginSeq',
              user: <String, dynamic>{
                'id': loginSeq,
                'role': loginSeq == 1 ? 'cashier' : 'business_owner',
              },
            ),
          );
        }),
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
          authRemoteLogoutExecutorProvider.overrideWithValue((token) async {
            if (!remoteLogoutEntered.isCompleted) {
              remoteLogoutEntered.complete();
            }
            await releaseRemoteLogout.future;
          }),
        ],
      );
      addTearDown(container.dispose);

      // Session 1 logs in, then starts logout while POST /auth/logout hangs.
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );
      final delayedLogout =
          container.read(authControllerProvider.notifier).logout();
      await remoteLogoutEntered.future;

      // Session 2 logs in cleanly while old remote logout is still awaiting network.
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255799999999',
            password: 'password456',
          );
      expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      expect(
        container.read(authControllerProvider).role,
        FoundationUserRole.businessOwner,
      );

      // Delayed remote logout finishes -> must preserve Session 2!
      releaseRemoteLogout.complete();
      await delayedLogout;

      expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      expect(
        container.read(authControllerProvider).role,
        FoundationUserRole.businessOwner,
      );
      expect(storage.tokens?.accessToken, 'acc-2');
      expect(refresher.hasActiveSession, isTrue);
    });

    test('sensitive credentials, tokens, passwords, and phone numbers never appear in logs', () async {
      final emittedLogs = <String>[];
      final logger = AppLogger(
        enabled: true,
        onLog: (_, msg) => emittedLogs.add(msg),
      );
      final config = _prodConfig();
      final storage = _TrackingStorage();

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (refreshToken) => DioAuthRefreshExecutor(
          config: config,
          logger: logger,
          idGenerator: IdempotencyKeyGenerator(),
          dioOverride: _stubDio(config, (options) async {
            return _jsonResponse(401, <String, dynamic>{
              'success': false,
              'error': <String, dynamic>{'code': 'unauth', 'message': 'Expired'},
              'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
            });
          }),
        ).call(refreshToken),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: logger,
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/auth/login') {
            return _jsonResponse(401, <String, dynamic>{
              'success': false,
              'error': <String, dynamic>{
                'code': 'invalid_credentials',
                'message': 'Bad credentials for 255712345678',
              },
              'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
            });
          }
          return _jsonResponse(401, <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{'code': 'unauth', 'message': 'Expired'},
            'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
          });
        }),
      );

      final logoutExecutor = DioAuthLogoutExecutor(
        config: config,
        logger: logger,
        idGenerator: IdempotencyKeyGenerator(),
        dioOverride: _stubDio(config, (options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }),
      );

      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          appLoggerProvider.overrideWithValue(logger),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
          authRemoteLogoutExecutorProvider.overrideWithValue(logoutExecutor.call),
        ],
      );
      addTearDown(container.dispose);

      // Exercise login failure, logout failure, and refresh failure.
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'SuperSecretPassword99!',
          );
      final seededTokens = TokenData(
        accessToken: 'tok-secret-access-xyz',
        refreshToken: 'tok-secret-refresh-xyz',
        expiresAt: DateTime.utc(2026, 12, 13, 12),
      );
      storage.tokens = seededTokens;
      refresher.markActiveSessionForTest(seededTokens);
      await logoutExecutor.call('tok-secret-access-xyz').catchError((Object _) {});
      await refresher.refreshSerialized().catchError((Object _) => TokenData(
            accessToken: '',
            refreshToken: '',
            expiresAt: DateTime.utc(2026),
          ));

      final combined = emittedLogs.join('\n');
      expect(combined, isNotEmpty);
      expect(combined, isNot(contains('SuperSecretPassword99!')));
      expect(combined, isNot(contains('tok-secret-access-xyz')));
      expect(combined, isNot(contains('tok-secret-refresh-xyz')));
      expect(combined, isNot(contains('255712345678')));
    });

    testWidgets('GoRouter blocks unauthenticated routes and enforces Owner vs Cashier role isolation', (tester) async {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      var nextLoginRole = 'cashier';
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/auth/login' || options.path == '/context') {
            return _jsonResponse(
              200,
              _authEnvelope(
                access: 'acc-route',
                refresh: 'ref-route',
                user: <String, dynamic>{'id': 7, 'role': nextLoginRole},
              ),
            );
          }
          return _jsonResponse(404, <String, dynamic>{});
        }),
      );
      final monitor = ConnectivityMonitor(adapter: _FakeConnectivityAdapter());
      addTearDown(monitor.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            secureStorageProvider.overrideWithValue(storage),
            connectivityMonitorProvider.overrideWithValue(monitor),
            authTokenRefresherProvider.overrideWithValue(refresher),
            apiClientProvider.overrideWithValue(client),
            authRemoteLogoutExecutorProvider.overrideWithValue((_) async {}),
          ],
          child: const EwarrantApp(),
        ),
      );
      await tester.pumpAndSettle();

      ProviderContainer readScope() =>
          ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

      // Unauthenticated user attempting /owner-dashboard stays blocked at /login.
      readScope().read(appRouterProvider).go(AppRoutes.ownerDashboard);
      await tester.pumpAndSettle();
      expect(find.text('Sign in to your account'), findsOneWidget);

      // Cashier attempting /owner-dashboard is forced back to Cashier Dashboard.
      await tester.enterText(find.byType(TextFormField).at(0), '255712345678');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.text('Branch Home'), findsOneWidget);
      expect(find.text('Test Electronics'), findsWidgets);

      readScope().read(appRouterProvider).go(AppRoutes.ownerDashboard);
      await tester.pumpAndSettle();
      expect(find.text('Branch Home'), findsOneWidget);
      expect(find.text('Operations'), findsNothing);

      // Switch to Owner login -> Owner attempting /cashier-dashboard is forced to Owner Dashboard.
      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in to your account'), findsOneWidget);

      nextLoginRole = 'business_owner';
      await tester.enterText(find.byType(TextFormField).at(0), '255712345678');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.text('Operations'), findsOneWidget);
      expect(find.text('Test Electronics'), findsWidgets);

      readScope().read(appRouterProvider).go(AppRoutes.cashierDashboard);
      await tester.pumpAndSettle();
      expect(find.text('Operations'), findsOneWidget);
      expect(find.text('Branch Home'), findsNothing);
    });
  });
}

class _FakeConnectivityAdapter implements NetworkConnectivityAdapter {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      const <ConnectivityResult>[ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream<List<ConnectivityResult>>.empty();
}
