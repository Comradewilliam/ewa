import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/connectivity_monitor.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryStorage implements SecureStorageService {
  _InMemoryStorage([this.tokens]);

  TokenData? tokens;
  bool throwOnRead = false;
  int replaceCalls = 0;
  int clearCalls = 0;

  @override
  Future<void> clearTokens() async {
    clearCalls++;
    tokens = null;
  }

  @override
  Future<TokenData?> readTokens() async {
    if (throwOnRead) {
      throw const StorageException();
    }
    return tokens;
  }

  @override
  Future<void> replaceTokensAtomically(TokenData next) async {
    replaceCalls++;
    tokens = next;
  }
}

class _FakeConnectivityAdapter implements NetworkConnectivityAdapter {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      const <ConnectivityResult>[ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream<List<ConnectivityResult>>.empty();
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions options,
    Future<void>? cancelFuture,
  ) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options, cancelFuture);
  }
}

ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _tokenEnvelope({
  required String access,
  required String refresh,
  String expiresAt = '2026-12-12T18:00:00Z',
}) {
  return <String, dynamic>{
    'success': true,
    'data': <String, dynamic>{
      'access_token': access,
      'refresh_token': refresh,
      'expires_at': expiresAt,
    },
    'meta': <String, dynamic>{
      'request_id': '0123456789abcdef0123456789abcdef',
      'server_time': '2026-12-12T10:30:00Z',
    },
  };
}

Map<String, dynamic> _errorEnvelope({
  required String code,
  required String message,
}) {
  return <String, dynamic>{
    'success': false,
    'error': <String, dynamic>{
      'code': code,
      'message': message,
    },
    'meta': <String, dynamic>{
      'request_id': '0123456789abcdef0123456789abcdef',
    },
  };
}

AppConfig _testConfig({
  AppEnvironment env = AppEnvironment.staging,
  String baseUrl = 'https://staging.invalid/api/v1',
}) {
  return AppConfig(
    environment: env,
    apiBaseUrl: baseUrl,
    appVariant: 'ewarrant',
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
    sendTimeout: const Duration(seconds: 5),
    enableDebugLogging: false,
  );
}

Dio _buildStubDio(
  AppConfig config,
  Future<ResponseBody> Function(RequestOptions, Future<void>?) handler,
) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.sendTimeout,
      headers: const <String, Object?>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
  dio.httpClientAdapter = _StubAdapter(handler);
  return dio;
}

void main() {
  group('C-01, H-02, H-03 — Wired Refresher, Concurrency, and Error Propagation', () {
    test('apiClientProvider wires the single shared authTokenRefresherProvider', () {
      final storage = _InMemoryStorage();
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig()),
          secureStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);

      final refresher = container.read(authTokenRefresherProvider);
      final client = container.read(apiClientProvider);

      expect(client.tokenRefresher, same(refresher));
    });

    test(
      'concurrent 401 responses trigger exactly one refresh, atomically replace tokens, and retry each once',
      () async {
        final config = _testConfig();
        final storage = _InMemoryStorage(
          TokenData(
            accessToken: 'acc-old',
            refreshToken: 'ref-old',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );

        var refreshHttpCalls = 0;
        final recordedPaths = <String, int>{};

        final refreshExecutor = DioAuthRefreshExecutor(
          config: config,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          dioOverride: _buildStubDio(config, (options, _) async {
            refreshHttpCalls++;
            expect(options.method, 'POST');
            expect(options.path, '/auth/refresh');
            expect(options.headers.containsKey('Authorization'), isFalse);
            expect(options.headers.containsKey('X-App-Variant'), isFalse);
            expect(options.headers.containsKey('Idempotency-Key'), isFalse);
            return _jsonResponse(
              200,
              _tokenEnvelope(access: 'acc-new', refresh: 'ref-new'),
            );
          }),
        );

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: refreshExecutor.call,
        )..markActiveSessionForTest(storage.tokens!);

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (options, _) async {
            recordedPaths[options.path] = (recordedPaths[options.path] ?? 0) + 1;
            if (options.headers['Authorization'] == 'Bearer acc-old') {
              return _jsonResponse(
                401,
                _errorEnvelope(code: 'token_expired', message: 'Expired'),
              );
            }
            expect(options.headers['Authorization'], 'Bearer acc-new');
            return _jsonResponse(200, <String, dynamic>{
              'success': true,
              'data': <String, dynamic>{'path': options.path},
              'meta': <String, dynamic>{
                'request_id': '0123456789abcdef0123456789abcdef',
              },
            });
          }),
        );

        final results = await Future.wait<String>([
          client.request('/me', method: 'GET', parser: (r) => (r! as Map)['data']['path'] as String),
          client.request('/context', method: 'GET', parser: (r) => (r! as Map)['data']['path'] as String),
          client.request('/warrants', method: 'GET', parser: (r) => (r! as Map)['data']['path'] as String),
        ]);

        expect(results, ['/me', '/context', '/warrants']);
        expect(refreshHttpCalls, 1);
        expect(storage.replaceCalls, 1);
        expect(storage.tokens?.accessToken, 'acc-new');
        expect(storage.tokens?.refreshToken, 'ref-new');
        expect(recordedPaths['/me'], 2);
        expect(recordedPaths['/context'], 2);
        expect(recordedPaths['/warrants'], 2);
      },
    );

    test(
      'eligible requests retry at most once; idempotent POST preserves exact Idempotency-Key; non-idempotent mutations are not replayed',
      () async {
        final config = _testConfig();
        final storage = _InMemoryStorage(
          TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );

        var refreshCount = 0;
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async {
            refreshCount++;
            return TokenData(
              accessToken: 'acc-$refreshCount',
              refreshToken: 'ref-$refreshCount',
              expiresAt: DateTime.utc(2026, 12, 12, 14),
            );
          },
        )..markActiveSessionForTest(storage.tokens!);

        var warrantGetCalls = 0;
        var warrantPostCalls = 0;
        var pushTokenCalls = 0;
        final seenPostKeys = <String?>[];

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (options, _) async {
            if (options.method == 'GET' && options.path == '/warrants') {
              warrantGetCalls++;
              return _jsonResponse(
                401,
                _errorEnvelope(code: 'unauthorized', message: 'Still rejected'),
              );
            }
            if (options.method == 'POST' && options.path == '/warrants') {
              warrantPostCalls++;
              seenPostKeys.add(options.headers['Idempotency-Key']?.toString());
              if (warrantPostCalls == 1) {
                return _jsonResponse(
                  401,
                  _errorEnvelope(code: 'token_expired', message: 'Expired'),
                );
              }
              return _jsonResponse(201, <String, dynamic>{'success': true});
            }
            if (options.method == 'POST' && options.path == '/devices/push-token') {
              pushTokenCalls++;
              return _jsonResponse(
                401,
                _errorEnvelope(code: 'token_expired', message: 'Expired'),
              );
            }
            return _jsonResponse(500, _errorEnvelope(code: 'err', message: 'err'));
          }),
        );

        // Eligible GET retries at most once even if retry still returns 401.
        await expectLater(
          () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
          throwsA(isA<UnauthorizedException>()),
        );
        expect(warrantGetCalls, 2);

        // Idempotent POST /warrants refreshes once and preserves exact Idempotency-Key.
        final key = IdempotencyKeyGenerator().generateUuidV4();
        await client.request<void>(
          '/warrants',
          method: 'POST',
          data: const <String, dynamic>{'product': 'TV'},
          idempotencyKey: key,
          parser: (_) {},
        );
        expect(warrantPostCalls, 2);
        expect(seenPostKeys, [key, key]);

        // Arbitrary non-idempotent mutation (POST /devices/push-token) MUST NOT replay.
        final refreshBeforePush = refreshCount;
        await expectLater(
          () => client.request<void>(
            '/devices/push-token',
            method: 'POST',
            data: const <String, dynamic>{'token': 'fcm-1'},
            parser: (_) {},
          ),
          throwsA(isA<UnauthorizedException>()),
        );
        expect(pushTokenCalls, 1);
        expect(refreshCount, refreshBeforePush);
      },
    );

    test(
      '401 during refresh clears invalid credentials and rejects original request without stale retry',
      () async {
        final config = _testConfig();
        final storage = _InMemoryStorage(
          TokenData(
            accessToken: 'acc-old',
            refreshToken: 'revoked-ref',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );

        var protectedCalls = 0;
        final refreshExecutor = DioAuthRefreshExecutor(
          config: config,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          dioOverride: _buildStubDio(config, (_, _) async {
            return _jsonResponse(
              401,
              _errorEnvelope(code: 'refresh_revoked', message: 'Refresh revoked'),
            );
          }),
        );

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: AuthTokenRefresher(
            storage: storage,
            executor: refreshExecutor.call,
          )..markActiveSessionForTest(storage.tokens!),
          dioOverride: _buildStubDio(config, (_, _) async {
            protectedCalls++;
            return _jsonResponse(
              401,
              _errorEnvelope(code: 'token_expired', message: 'Expired'),
            );
          }),
        );

        await expectLater(
          () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
          throwsA(isA<UnauthorizedException>()),
        );

        expect(protectedCalls, 1);
        expect(storage.tokens, isNull);
      },
    );

    test(
      'refresh timeout preserves credentials, skips stale retry, and propagates NetworkTimeoutException',
      () async {
        final config = _testConfig();
        final initialTokens = TokenData(
          accessToken: 'acc-1',
          refreshToken: 'ref-1',
          expiresAt: DateTime.utc(2026, 12, 12, 12),
        );
        final storage = _InMemoryStorage(initialTokens);

        var protectedCalls = 0;
        final refreshExecutor = DioAuthRefreshExecutor(
          config: config,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          dioOverride: _buildStubDio(config, (options, _) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
            );
          }),
        );

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: AuthTokenRefresher(
            storage: storage,
            executor: refreshExecutor.call,
          )..markActiveSessionForTest(storage.tokens!),
          dioOverride: _buildStubDio(config, (_, _) async {
            protectedCalls++;
            return _jsonResponse(
              401,
              _errorEnvelope(code: 'token_expired', message: 'Expired'),
            );
          }),
        );

        await expectLater(
          () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
          throwsA(isA<NetworkTimeoutException>()),
        );

        expect(protectedCalls, 1);
        expect(storage.tokens?.refreshToken, 'ref-1');
        expect(storage.clearCalls, 0);
      },
    );

    test(
      'backend unreachable during refresh preserves credentials and is NOT mapped to UnauthorizedException',
      () async {
        final config = _testConfig();
        final storage = _InMemoryStorage(
          TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );
        final monitor = ConnectivityMonitor(adapter: _FakeConnectivityAdapter());
        await monitor.initialize();

        var protectedCalls = 0;
        final refreshExecutor = DioAuthRefreshExecutor(
          config: config,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          connectivityMonitor: monitor,
          dioOverride: _buildStubDio(config, (options, _) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }),
        );

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          connectivityMonitor: monitor,
          tokenRefresher: AuthTokenRefresher(
            storage: storage,
            executor: refreshExecutor.call,
          )..markActiveSessionForTest(storage.tokens!),
          dioOverride: _buildStubDio(config, (_, _) async {
            protectedCalls++;
            return _jsonResponse(
              401,
              _errorEnvelope(code: 'token_expired', message: 'Expired'),
            );
          }),
        );

        await expectLater(
          () => client.request<void>('/context', method: 'GET', parser: (_) {}),
          throwsA(isA<BackendUnreachableException>()),
        );

        expect(protectedCalls, 1);
        expect(storage.tokens?.refreshToken, 'ref-1');
        expect(
          monitor.current.backendStatus,
          BackendReachabilityStatus.unreachable,
        );
        await monitor.dispose();
      },
    );

    test(
      'logout during an in-flight refresh cannot resurrect tokens or update authenticated state',
      () async {
        final config = _testConfig();
        final storage = _InMemoryStorage(
          TokenData(
            accessToken: 'acc-old',
            refreshToken: 'ref-old',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );

        final refreshStarted = Completer<void>();
        final releaseRefresh = Completer<TokenData>();

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) {
            if (!refreshStarted.isCompleted) {
              refreshStarted.complete();
            }
            return releaseRefresh.future;
          },
        )..markActiveSessionForTest(storage.tokens!);

        var protectedCalls = 0;
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (_, _) async {
            protectedCalls++;
            return _jsonResponse(
              401,
              _errorEnvelope(code: 'token_expired', message: 'Expired'),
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

        final pendingRequest = client.request<void>(
          '/warrants',
          method: 'GET',
          parser: (_) {},
        );

        await refreshStarted.future;

        // User logs out while network refresh is still in flight.
        await container.read(authControllerProvider.notifier).logout();
        expect(storage.tokens, isNull);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );

        // Slow network refresh now finishes returning new tokens.
        releaseRefresh.complete(
          TokenData(
            accessToken: 'acc-resurrected',
            refreshToken: 'ref-resurrected',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
          ),
        );

        await expectLater(
          pendingRequest,
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );

        expect(protectedCalls, 1);
        expect(storage.tokens, isNull);
        expect(storage.replaceCalls, 0);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );
      },
    );
  });

  group('C-02 — Stored-Session Restoration Lifecycle', () {
    final fixedNow = DateTime.utc(2026, 12, 12, 12, 0, 0);

    ProviderContainer buildSessionContainer({
      required _InMemoryStorage storage,
      required AuthTokenRefresher refresher,
      required ApiClient client,
    }) {
      return ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig()),
          clockProvider.overrideWithValue(() => fixedNow),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
        ],
      );
    }

    test('missing stored tokens lead to unauthenticated state with zero HTTP calls', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage();
      var httpCalls = 0;

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) => throw StateError('Should not refresh'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _buildStubDio(config, (_, _) async {
          httpCalls++;
          return _jsonResponse(200, <String, dynamic>{});
        }),
      );

      final container = buildSessionContainer(
        storage: storage,
        refresher: refresher,
        client: client,
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();

      final authState = container.read(authControllerProvider);
      expect(authState.status, AuthStatus.unauthenticated);
      expect(httpCalls, 0);
    });

    test('valid stored tokens restore session via /context and handle extra unknown schema fields', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-valid',
          refreshToken: 'ref-valid',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        ),
      );
      var refreshCalls = 0;
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async {
          refreshCalls++;
          throw StateError('Should not refresh valid token');
        },
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _buildStubDio(config, (options, _) async {
          expect(options.path, '/context');
          expect(options.headers['Authorization'], 'Bearer acc-valid');
          return _jsonResponse(200, <String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'user': <String, dynamic>{
                'id': 9,
                'role': 'business_owner',
                'undocumented_extra': <String, dynamic>{'nested': true},
              },
              'business': <String, dynamic>{
                'id': 341,
                'undocumented_flag': 'alpha',
              },
              'permissions': <String>['view_warrants', 'custom_future_perm'],
              'stores': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'name': 'Main', 'code': 'M1'},
              ],
              'active_store_id': 1,
            },
            'meta': <String, dynamic>{
              'request_id': '0123456789abcdef0123456789abcdef',
            },
          });
        }),
      );

      final container = buildSessionContainer(
        storage: storage,
        refresher: refresher,
        client: client,
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();

      final authState = container.read(authControllerProvider);
      expect(refreshCalls, 0);
      expect(authState.status, AuthStatus.authenticated);
      expect(authState.role, FoundationUserRole.businessOwner);
      expect(authState.isMockSession, isFalse);
      expect(authState.context?.user['undocumented_extra'], isNotNull);
    });

    test('expired access token triggers refresh before /context during restoration', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-expired',
          refreshToken: 'ref-valid',
          expiresAt: fixedNow.subtract(const Duration(minutes: 1)),
        ),
      );

      var refreshCalls = 0;
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (refreshToken) async {
          refreshCalls++;
          expect(refreshToken, 'ref-valid');
          return TokenData(
            accessToken: 'acc-refreshed',
            refreshToken: 'ref-rotated',
            expiresAt: fixedNow.add(const Duration(minutes: 15)),
          );
        },
      );

      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _buildStubDio(config, (options, _) async {
          expect(options.path, '/context');
          expect(options.headers['Authorization'], 'Bearer acc-refreshed');
          return _jsonResponse(200, <String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'user': <String, dynamic>{'id': 12, 'role': 'cashier'},
              'business': <String, dynamic>{'id': 341},
              'permissions': <String>['create_warrant'],
              'stores': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'name': 'Main'},
              ],
              'active_store_id': 1,
            },
            'meta': <String, dynamic>{
              'request_id': '0123456789abcdef0123456789abcdef',
            },
          });
        }),
      );

      final container = buildSessionContainer(
        storage: storage,
        refresher: refresher,
        client: client,
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();

      final authState = container.read(authControllerProvider);
      expect(refreshCalls, 1);
      expect(storage.tokens?.refreshToken, 'ref-rotated');
      expect(authState.status, AuthStatus.authenticated);
      expect(authState.role, FoundationUserRole.cashier);
      expect(authState.isMockSession, isFalse);
    });

    test('definitively rejected refresh clears credentials and requires login', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-expired',
          refreshToken: 'ref-revoked',
          expiresAt: fixedNow.subtract(const Duration(minutes: 1)),
        ),
      );

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw const UnauthorizedException(
          message: 'Refresh token revoked.',
          code: 'refresh_revoked',
        ),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _buildStubDio(config, (_, _) async => _jsonResponse(500, <String, dynamic>{})),
      );

      final container = buildSessionContainer(
        storage: storage,
        refresher: refresher,
        client: client,
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();

      final authState = container.read(authControllerProvider);
      expect(storage.tokens, isNull);
      expect(authState.isAuthenticated, isFalse);
      expect(authState.status, AuthStatus.error);
      expect(authState.failureKind, AuthFailureKind.unauthorized);
      expect(authState.canRetryRestore, isFalse);
    });

    test('offline restoration preserves credentials, provides recoverable state, and retries cleanly', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-valid',
          refreshToken: 'ref-valid',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        ),
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) => throw StateError('Unexpected refresh'),
      );

      var online = false;
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _buildStubDio(config, (options, _) async {
          if (!online) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }
          return _jsonResponse(200, <String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'user': <String, dynamic>{'id': 9, 'role': 'business_owner'},
              'business': <String, dynamic>{'id': 341},
              'permissions': <String>[],
              'stores': <Map<String, dynamic>>[],
              'active_store_id': null,
            },
            'meta': <String, dynamic>{
              'request_id': '0123456789abcdef0123456789abcdef',
            },
          });
        }),
      );

      final container = buildSessionContainer(
        storage: storage,
        refresher: refresher,
        client: client,
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();

      var authState = container.read(authControllerProvider);
      expect(storage.tokens?.refreshToken, 'ref-valid');
      expect(authState.isAuthenticated, isFalse);
      expect(authState.failureKind, AuthFailureKind.networkRecoverable);
      expect(authState.canRetryRestore, isTrue);

      // Network recovers -> retry succeeds using preserved credentials.
      online = true;
      await container.read(authControllerProvider.notifier).retrySessionRestore();

      authState = container.read(authControllerProvider);
      expect(authState.status, AuthStatus.authenticated);
      expect(authState.role, FoundationUserRole.businessOwner);
    });

    test('secure-storage failure during restoration reports AuthFailureKind.storage error', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage()..throwOnRead = true;
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) => throw StateError('Should not refresh'),
      );
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _buildStubDio(config, (_, _) async => _jsonResponse(200, <String, dynamic>{})),
      );

      final container = buildSessionContainer(
        storage: storage,
        refresher: refresher,
        client: client,
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();

      final authState = container.read(authControllerProvider);
      expect(authState.isAuthenticated, isFalse);
      expect(authState.status, AuthStatus.error);
      expect(authState.failureKind, AuthFailureKind.storage);
      expect(authState.canRetryRestore, isFalse);
    });
  });

  group('H-01 & H-04 — Centralized Endpoint Header & Exception Policies', () {
    test('X-App-Variant is attached ONLY to POST /auth/login and stripped elsewhere', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-1',
          refreshToken: 'ref-1',
          expiresAt: DateTime.utc(2026, 12, 12, 18),
        ),
      );
      final capturedHeadersByRoute = <String, Map<String, dynamic>>{};
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        )..markActiveSessionForTest(storage.tokens!),
        dioOverride: _buildStubDio(config, (options, _) async {
          capturedHeadersByRoute['${options.method} ${options.path}'] =
              Map<String, dynamic>.from(options.headers);
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );

      final uuid = IdempotencyKeyGenerator().generateUuidV4();
      await client.request<void>(
        '/auth/login',
        method: 'POST',
        data: const <String, dynamic>{'phone': '255700000000', 'password': 'x'},
        parser: (_) {},
      );
      await client.request<void>('/health', method: 'GET', parser: (_) {});
      await client.request<void>(
        '/auth/refresh',
        method: 'POST',
        headers: <String, dynamic>{'X-App-Variant': 'spoofed'},
        data: const <String, dynamic>{'refresh_token': 'ref-1'},
        parser: (_) {},
      );
      await client.request<void>('/auth/logout', method: 'POST', parser: (_) {});
      await client.request<void>('/me', method: 'GET', parser: (_) {});
      await client.request<void>('/context', method: 'GET', parser: (_) {});
      await client.request<void>(
        '/context/store',
        method: 'PUT',
        data: const <String, dynamic>{'store_id': 1},
        parser: (_) {},
      );
      await client.request<void>(
        '/warrants',
        method: 'POST',
        headers: <String, dynamic>{'x-app-variant': 'spoofed'},
        idempotencyKey: uuid,
        data: const <String, dynamic>{'item': 1},
        parser: (_) {},
      );

      expect(
        capturedHeadersByRoute['POST /auth/login']?['X-App-Variant'],
        'ewarrant',
      );
      for (final entry in capturedHeadersByRoute.entries) {
        if (entry.key == 'POST /auth/login') continue;
        expect(
          entry.value.keys.map((k) => k.toLowerCase()),
          isNot(contains('x-app-variant')),
          reason: 'X-App-Variant must be absent on ${entry.key}',
        );
      }
    });

    test('Authorization is omitted from /health, /auth/login, and /auth/refresh and sent on protected routes', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-secret',
          refreshToken: 'ref-secret',
          expiresAt: DateTime.utc(2026, 12, 12, 18),
        ),
      );
      final capturedHeadersByRoute = <String, Map<String, dynamic>>{};
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        )..markActiveSessionForTest(storage.tokens!),
        dioOverride: _buildStubDio(config, (options, _) async {
          capturedHeadersByRoute['${options.method} ${options.path}'] =
              Map<String, dynamic>.from(options.headers);
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );

      await client.request<void>(
        '/health',
        method: 'GET',
        headers: <String, dynamic>{'Authorization': 'Bearer spoof'},
        parser: (_) {},
      );
      await client.request<void>('/auth/login', method: 'POST', parser: (_) {});
      await client.request<void>('/auth/refresh', method: 'POST', parser: (_) {});
      await client.request<void>('/auth/logout', method: 'POST', parser: (_) {});
      await client.request<void>('/context', method: 'GET', parser: (_) {});

      for (final route in ['GET /health', 'POST /auth/login', 'POST /auth/refresh']) {
        expect(
          capturedHeadersByRoute[route]?.keys.map((k) => k.toLowerCase()),
          isNot(contains('authorization')),
          reason: 'Authorization must be omitted on $route',
        );
      }
      expect(
        capturedHeadersByRoute['POST /auth/logout']?['Authorization'],
        'Bearer acc-secret',
      );
      expect(
        capturedHeadersByRoute['GET /context']?['Authorization'],
        'Bearer acc-secret',
      );
    });

    test('Idempotency-Key is mandatory UUID on the four documented mutations and omitted elsewhere', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-1',
          refreshToken: 'ref-1',
          expiresAt: DateTime.utc(2026, 12, 12, 18),
        ),
      );

      var httpCalls = 0;
      final capturedHeadersByRoute = <String, Map<String, dynamic>>{};
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        )..markActiveSessionForTest(storage.tokens!),
        dioOverride: _buildStubDio(config, (options, _) async {
          httpCalls++;
          capturedHeadersByRoute['${options.method} ${options.path}'] =
              Map<String, dynamic>.from(options.headers);
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );

      const idempotentRoutes = <String>[
        '/warrants',
        '/stock/receipts',
        '/sales',
        '/invoices',
      ];

      // Missing key or invalid UUID rejects immediately before HTTP transport.
      for (final path in idempotentRoutes) {
        await expectLater(
          () => client.request<void>(
            path,
            method: 'POST',
            data: const <String, dynamic>{'test': true},
            parser: (_) {},
          ),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.code,
              'code',
              'missing_idempotency_key',
            ),
          ),
        );

        await expectLater(
          () => client.request<void>(
            path,
            method: 'POST',
            idempotencyKey: 'not-a-uuid',
            data: const <String, dynamic>{'test': true},
            parser: (_) {},
          ),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.code,
              'code',
              'invalid_idempotency_key',
            ),
          ),
        );
      }
      expect(httpCalls, 0);

      // Valid UUID attaches exact header on all four documented mutations.
      final validUuid = IdempotencyKeyGenerator().generateUuidV4();
      for (final path in idempotentRoutes) {
        await client.request<void>(
          path,
          method: 'POST',
          idempotencyKey: validUuid,
          data: const <String, dynamic>{'test': true},
          parser: (_) {},
        );
        expect(
          capturedHeadersByRoute['POST $path']?['Idempotency-Key'],
          validUuid,
        );
      }

      // Unrelated routes omit Idempotency-Key even if passed by caller.
      await client.request<void>(
        '/warrants',
        method: 'GET',
        idempotencyKey: validUuid,
        parser: (_) {},
      );
      await client.request<void>(
        '/auth/logout',
        method: 'POST',
        idempotencyKey: validUuid,
        parser: (_) {},
      );
      await client.request<void>(
        '/devices/push-token',
        method: 'POST',
        idempotencyKey: validUuid,
        parser: (_) {},
      );

      for (final route in [
        'GET /warrants',
        'POST /auth/logout',
        'POST /devices/push-token',
      ]) {
        expect(
          capturedHeadersByRoute[route]?.keys.map((k) => k.toLowerCase()),
          isNot(contains('idempotency-key')),
          reason: 'Idempotency-Key must be omitted on $route',
        );
      }
    });

    test('handles cancellation, 403, 409, 429, and empty-baseUrl ConfigurationException', () async {
      final config = _testConfig();
      final storage = _InMemoryStorage(
        TokenData(
          accessToken: 'acc-1',
          refreshToken: 'ref-1',
          expiresAt: DateTime.utc(2026, 12, 12, 18),
        ),
      );

      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        )..markActiveSessionForTest(storage.tokens!),
        dioOverride: _buildStubDio(config, (options, cancelFuture) async {
          if (cancelFuture != null && options.path == '/slow') {
            await cancelFuture;
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.cancel,
            );
          }
          if (options.path == '/forbidden') {
            return _jsonResponse(
              403,
              _errorEnvelope(
                code: 'insufficient_permissions',
                message: 'Permission denied',
              ),
            );
          }
          if (options.path == '/warrants') {
            return _jsonResponse(
              409,
              _errorEnvelope(
                code: 'idempotency_conflict',
                message: 'Key reused with different payload',
              ),
            );
          }
          if (options.path == '/auth/login') {
            return ResponseBody.fromString(
              jsonEncode(
                _errorEnvelope(
                  code: 'rate_limited',
                  message: 'Too many attempts',
                ),
              ),
              429,
              headers: <String, List<String>>{
                Headers.contentTypeHeader: <String>[Headers.jsonContentType],
                'retry-after': <String>['45'],
              },
            );
          }
          return _jsonResponse(200, <String, dynamic>{});
        }),
      );

      // CancelToken cancellation.
      final cancelToken = CancelToken();
      final slowCall = client.request<void>(
        '/slow',
        method: 'GET',
        cancelToken: cancelToken,
        parser: (_) {},
      );
      cancelToken.cancel('user navigated away');
      await expectLater(slowCall, throwsA(isA<CancelledException>()));

      // 403 Forbidden.
      await expectLater(
        () => client.request<void>('/forbidden', method: 'GET', parser: (_) {}),
        throwsA(
          isA<ForbiddenException>().having(
            (e) => e.code,
            'code',
            'insufficient_permissions',
          ),
        ),
      );

      // 409 IdempotencyConflictException.
      await expectLater(
        () => client.request<void>(
          '/warrants',
          method: 'POST',
          idempotencyKey: IdempotencyKeyGenerator().generateUuidV4(),
          parser: (_) {},
        ),
        throwsA(isA<IdempotencyConflictException>()),
      );

      // 429 RateLimitedException with Retry-After.
      await expectLater(
        () => client.request<void>('/auth/login', method: 'POST', parser: (_) {}),
        throwsA(
          isA<RateLimitedException>().having(
            (e) => e.retryAfterSeconds,
            'retryAfterSeconds',
            45,
          ),
        ),
      );

      // Empty baseUrl -> ConfigurationException before HTTP transport.
      final unconfiguredClient = ApiClient(
        config: _testConfig(env: AppEnvironment.staging, baseUrl: ''),
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        ),
      );
      await expectLater(
        () => unconfiguredClient.request<void>('/health', method: 'GET', parser: (_) {}),
        throwsA(isA<ConfigurationException>()),
      );
    });
  });

  group('Task 005B-Final Section A — Delayed Storage & Generation Concurrency', () {
    test(
      'paused refresh persistence resumed after logout leaves zero credentials and unauthenticated state',
      () async {
        final persistEntered = Completer<void>();
        final releasePersist = Completer<void>();
        final initialTokens = TokenData(
          accessToken: 'acc-old',
          refreshToken: 'ref-old',
          expiresAt: DateTime.utc(2026, 12, 12, 12),
        );
        final storage = _DelayedWriteStorage(
          initialTokens: initialTokens,
          onReplace: (tokens) async {
            if (tokens.accessToken == 'acc-stale-rotated') {
              if (!persistEntered.isCompleted) {
                persistEntered.complete();
              }
              await releasePersist.future;
            }
          },
        );

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => TokenData(
            accessToken: 'acc-stale-rotated',
            refreshToken: 'ref-stale-rotated',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
          ),
        )..markActiveSessionForTest(initialTokens);

        final config = _testConfig();
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (_, _) async => _jsonResponse(200, <String, dynamic>{})),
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

        // 1. Start refresh and pause inside token persistence.
        final refreshFuture = refresher.refreshSerialized();
        await persistEntered.future;

        // 2. Execute logout and allow secure storage clearing to complete.
        await container.read(authControllerProvider.notifier).logout();
        expect(await storage.readTokens(), isNull);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );

        // 3. Resume delayed refresh persistence operation.
        releasePersist.complete();
        await expectLater(
          refreshFuture,
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );

        // 4 & 5. Assert zero credentials restored and state remains unauthenticated.
        expect(await storage.readTokens(), isNull);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );
      },
    );

    test(
      'old refresh cannot overwrite a newly authenticated session (executor or persistence delay)',
      () async {
        final persistEntered = Completer<void>();
        final releaseOldPersist = Completer<void>();
        final initialTokens = TokenData(
          accessToken: 'acc-user-a',
          refreshToken: 'ref-user-a',
          expiresAt: DateTime.utc(2026, 12, 12, 12),
        );
        final storage = _DelayedWriteStorage(
          initialTokens: initialTokens,
          onReplace: (tokens) async {
            if (tokens.accessToken == 'acc-user-a-rotated') {
              if (!persistEntered.isCompleted) {
                persistEntered.complete();
              }
              await releaseOldPersist.future;
            }
          },
        );

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => TokenData(
            accessToken: 'acc-user-a-rotated',
            refreshToken: 'ref-user-a-rotated',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
          ),
        )..markActiveSessionForTest(initialTokens);

        final config = _testConfig();
        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
          ],
        );
        addTearDown(container.dispose);

        final oldRefreshFuture = refresher.refreshSerialized();
        await persistEntered.future;

        // User A logs out, then User B logs in and establishes a fresh session.
        await container.read(authControllerProvider.notifier).logout();
        final userBTokens = TokenData(
          accessToken: 'acc-user-b',
          refreshToken: 'ref-user-b',
          expiresAt: DateTime.utc(2026, 12, 12, 16),
        );
        await refresher.establishSessionTokens(userBTokens);

        // Old User A delayed write resumes -> must never leave User A tokens or wipe User B.
        releaseOldPersist.complete();
        await expectLater(
          oldRefreshFuture,
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );

        final stored = await storage.readTokens();
        expect(stored?.accessToken, 'acc-user-b');
        expect(stored?.refreshToken, 'ref-user-b');
      },
    );

    test(
      'concurrent logout calls with delayed storage clearing do not restore credentials',
      () async {
        final clearOneStarted = Completer<void>();
        final releaseClearOne = Completer<void>();
        var clearCount = 0;

        final storage = _DelayedWriteStorage(
          initialTokens: TokenData(
            accessToken: 'acc-active',
            refreshToken: 'ref-active',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
          ),
          onClear: () async {
            clearCount++;
            if (clearCount == 1) {
              clearOneStarted.complete();
              await releaseClearOne.future;
            }
          },
        );

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unexpected refresh'),
        );
        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig()),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
          ],
        );
        addTearDown(container.dispose);

        container.read(authControllerProvider.notifier).enterMockShell(
              FoundationUserRole.businessOwner,
            );

        final logout1 = container.read(authControllerProvider.notifier).logout();
        await clearOneStarted.future;
        final logout2 = container.read(authControllerProvider.notifier).logout();
        releaseClearOne.complete();

        await Future.wait([logout1, logout2]);

        expect(await storage.readTokens(), isNull);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );
      },
    );

    test(
      'in-flight session restoration cannot update state after logout invalidates its generation',
      () async {
        final config = _testConfig();
        final fixedNow = DateTime.utc(2026, 12, 12, 12);
        final storage = _InMemoryStorage(
          TokenData(
            accessToken: 'acc-valid',
            refreshToken: 'ref-valid',
            expiresAt: fixedNow.add(const Duration(minutes: 10)),
          ),
        );

        final contextRequestStarted = Completer<void>();
        final releaseContextRequest = Completer<ResponseBody>();

        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unexpected refresh'),
        );
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (_, _) {
            if (!contextRequestStarted.isCompleted) {
              contextRequestStarted.complete();
            }
            return releaseContextRequest.future;
          }),
        );

        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            clockProvider.overrideWithValue(() => fixedNow),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        final restoreFuture =
            container.read(authControllerProvider.notifier).initializeSession();
        await contextRequestStarted.future;

        // Logout runs while /context request is in flight.
        await container.read(authControllerProvider.notifier).logout();
        expect(await storage.readTokens(), isNull);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );

        // Delayed /context completes with authenticated Owner payload -> ignored.
        releaseContextRequest.complete(
          _jsonResponse(200, <String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'user': <String, dynamic>{'id': 9, 'role': 'business_owner'},
              'business': <String, dynamic>{'id': 341},
              'permissions': <String>[],
              'stores': <Map<String, dynamic>>[],
              'active_store_id': null,
            },
            'meta': <String, dynamic>{
              'request_id': '0123456789abcdef0123456789abcdef',
            },
          }),
        );
        await restoreFuture;

        expect(await storage.readTokens(), isNull);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );
        expect(container.read(authControllerProvider).isAuthenticated, isFalse);
      },
    );
  });
}

class _DelayedWriteStorage implements SecureStorageService {
  _DelayedWriteStorage({
    TokenData? initialTokens,
    this.onReplace,
    this.onClear,
  }) : _tokens = initialTokens;

  TokenData? _tokens;
  final Future<void> Function(TokenData tokens)? onReplace;
  final Future<void> Function()? onClear;

  @override
  Future<TokenData?> readTokens() async => _tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData tokens) async {
    await onReplace?.call(tokens);
    _tokens = tokens;
  }

  @override
  Future<void> clearTokens() async {
    await onClear?.call();
    _tokens = null;
  }
}
