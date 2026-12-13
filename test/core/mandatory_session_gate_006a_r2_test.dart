import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TrackingStorage implements SecureStorageService {
  _TrackingStorage({
    TokenData? initialTokens,
    this.onRead,
    this.onReplace,
  }) : tokens = initialTokens;

  TokenData? tokens;
  int readCalls = 0;
  int replaceCalls = 0;
  int clearCalls = 0;
  final Future<void> Function()? onRead;
  final Future<void> Function(TokenData next)? onReplace;

  @override
  Future<TokenData?> readTokens() async {
    readCalls++;
    await onRead?.call();
    return tokens;
  }

  @override
  Future<void> replaceTokensAtomically(TokenData next) async {
    replaceCalls++;
    await onReplace?.call(next);
    tokens = next;
  }

  @override
  Future<void> clearTokens() async {
    clearCalls++;
    tokens = null;
  }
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

AppConfig _prodConfig() {
  return const AppConfig(
    environment: AppEnvironment.production,
    apiBaseUrl: 'https://ewarrant.co.tz/api/v1',
    appVariant: 'ewarrant',
    connectTimeout: Duration(seconds: 5),
    receiveTimeout: Duration(seconds: 5),
    sendTimeout: Duration(seconds: 5),
    enableDebugLogging: false,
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

ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _contextEnvelope({
  String role = 'business_owner',
}) {
  return <String, dynamic>{
    'success': true,
    'data': <String, dynamic>{
      'user': <String, dynamic>{'id': 42, 'role': role},
      'business': <String, dynamic>{'id': 341, 'name': 'Test Business'},
      'permissions': <String>['warrants:read'],
      'stores': const <Map<String, dynamic>>[],
      'active_store_id': null,
    },
    'meta': <String, dynamic>{
      'request_id': '0123456789abcdef0123456789abcdef',
    },
  };
}

void main() {
  final fixedNow = DateTime.utc(2026, 12, 13, 7, 0);

  group('S09 — Mandatory Session Gate in ApiClient', () {
    test('1. ApiClient enforces a single shared non-nullable AuthTokenRefresher with AuthController', () {
      final config = _prodConfig();
      final storage = _TrackingStorage();
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);

      final refresher = container.read(authTokenRefresherProvider);
      final client = container.read(apiClientProvider);

      expect(client.tokenRefresher, isA<AuthTokenRefresher>());
      expect(client.tokenRefresher, same(refresher));
    });

    test('2 & 3. Protected requests are rejected while uninitialized without reading token storage, while public endpoints still work', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage(
        initialTokens: TokenData(
          accessToken: 'acc-uninitialized-secret',
          refreshToken: 'ref-uninitialized-secret',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        ),
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final seenPublicPaths = <String>[];
      final seenProtectedPaths = <String>[];

      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/health' || options.path == '/auth/login') {
            seenPublicPaths.add(options.path);
            return _jsonResponse(200, <String, dynamic>{'success': true});
          }
          seenProtectedPaths.add(options.path);
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );

      expect(refresher.sessionState, InMemorySessionState.uninitialized);

      final uuid = IdempotencyKeyGenerator().generateUuidV4();
      final protectedCalls = <(String, String, String?)>[
        ('GET', '/warrants', null),
        ('GET', '/me', null),
        ('GET', '/context', null),
        ('POST', '/warrants', uuid),
        ('POST', '/stock/receipts', uuid),
        ('POST', '/sales', uuid),
        ('POST', '/invoices', uuid),
        ('POST', '/auth/logout', null),
      ];

      for (final (method, path, key) in protectedCalls) {
        await expectLater(
          () => client.request<void>(
            path,
            method: method,
            idempotencyKey: key,
            parser: (_) {},
          ),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_not_ready',
            ),
          ),
          reason: '$method $path must reject while uninitialized',
        );
      }

      expect(storage.readCalls, 0);
      expect(seenProtectedPaths, isEmpty);

      // Public endpoints remain operational without an active session.
      await client.request<void>('/health', method: 'GET', parser: (_) {});
      await client.request<void>('/auth/login', method: 'POST', parser: (_) {});
      expect(seenPublicPaths, ['/health', '/auth/login']);
      expect(storage.readCalls, 0);
    });

    test('4. Invalidated requests remain rejected without reading token storage', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage(
        initialTokens: TokenData(
          accessToken: 'acc-stale',
          refreshToken: 'ref-stale',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        ),
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      )..invalidateSession();

      var httpCalls = 0;
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (_) async {
          httpCalls++;
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );

      for (final path in ['/warrants', '/me', '/context']) {
        await expectLater(
          () => client.request<void>(path, method: 'GET', parser: (_) {}),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );
      }

      expect(storage.readCalls, 0);
      expect(httpCalls, 0);
    });

    test('5 & 6. Restoring allows only GET /context, rejects unrelated calls, and re-checks readiness after async storage read', () async {
      final config = _prodConfig();
      final tokens = TokenData(
        accessToken: 'acc-restore',
        refreshToken: 'ref-restore',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final readEntered = Completer<void>();
      final releaseRead = Completer<void>();
      var pauseNextRead = false;

      final storage = _TrackingStorage(
        initialTokens: tokens,
        onRead: () async {
          if (pauseNextRead) {
            pauseNextRead = false;
            readEntered.complete();
            await releaseRead.future;
          }
        },
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      )..beginSessionRestoration(tokens, expectedGeneration: 0);

      final seenPaths = <String>[];
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          seenPaths.add(options.path);
          return _jsonResponse(200, _contextEnvelope());
        }),
      );

      for (final path in ['/warrants', '/me', '/sales', '/dashboard']) {
        await expectLater(
          () => client.request<void>(path, method: 'GET', parser: (_) {}),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_restoring',
            ),
          ),
        );
      }
      expect(storage.readCalls, 0);
      expect(seenPaths, isEmpty);

      // GET /context succeeds in restoring.
      await client.request<void>('/context', method: 'GET', parser: (_) {});
      expect(seenPaths, ['/context']);

      // Re-check after async storage read: invalidation during readTokens() rejects before transport.
      pauseNextRead = true;
      final inFlightContext = client.request<void>(
        '/context',
        method: 'GET',
        parser: (_) {},
      );
      await readEntered.future;
      refresher.invalidateSession();
      releaseRead.complete();

      await expectLater(
        inFlightContext,
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.code,
            'code',
            'session_invalidated',
          ),
        ),
      );
      expect(seenPaths, ['/context']);
    });

    test('7. Active sessions permit protected requests with Bearer header and idempotency key', () async {
      final config = _prodConfig();
      final tokens = TokenData(
        accessToken: 'acc-active',
        refreshToken: 'ref-active',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final storage = _TrackingStorage(initialTokens: tokens);
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      )..markActiveSessionForTest(tokens);

      String? seenAuthHeader;
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          seenAuthHeader = options.headers['Authorization'] as String?;
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );

      await client.request<void>(
        '/warrants',
        method: 'POST',
        idempotencyKey: IdempotencyKeyGenerator().generateUuidV4(),
        data: const <String, dynamic>{'sample': true},
        parser: (_) {},
      );
      expect(seenAuthHeader, 'Bearer acc-active');
    });
  });

  group('S10 — Restrict Refresh to Valid Session Lifecycles', () {
    test('8 & 9. refreshSerialized() rejects uninitialized and invalidated sessions without invoking executor or clearing stored tokens', () async {
      final tokens = TokenData(
        accessToken: 'acc-seed',
        refreshToken: 'ref-seed',
        expiresAt: fixedNow.subtract(const Duration(minutes: 5)),
      );
      final storage = _TrackingStorage(initialTokens: tokens);
      var executorCalls = 0;
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async {
          executorCalls++;
          return TokenData(
            accessToken: 'acc-should-never-happen',
            refreshToken: 'ref-should-never-happen',
            expiresAt: fixedNow.add(const Duration(minutes: 15)),
          );
        },
      );

      // 8. Uninitialized rejects without becoming active or deleting stored tokens.
      expect(refresher.sessionState, InMemorySessionState.uninitialized);
      await expectLater(
        () => refresher.refreshSerialized(),
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.code,
            'code',
            'session_not_ready',
          ),
        ),
      );
      expect(refresher.sessionState, InMemorySessionState.uninitialized);
      expect(refresher.hasActiveSession, isFalse);
      expect(executorCalls, 0);
      expect(storage.clearCalls, 0);
      expect(storage.tokens?.refreshToken, 'ref-seed');

      // 9. Invalidated rejects explicitly without invoking executor.
      refresher.invalidateSession();
      expect(refresher.sessionState, InMemorySessionState.invalidated);
      await expectLater(
        () => refresher.refreshSerialized(),
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.code,
            'code',
            'session_invalidated',
          ),
        ),
      );
      expect(refresher.sessionState, InMemorySessionState.invalidated);
      expect(executorCalls, 0);
    });

    test('10. refreshSerialized() rotates tokens cleanly for active sessions and remains active', () async {
      final initial = TokenData(
        accessToken: 'acc-v1',
        refreshToken: 'ref-v1',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final storage = _TrackingStorage(initialTokens: initial);
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (refreshToken) async {
          expect(refreshToken, 'ref-v1');
          return TokenData(
            accessToken: 'acc-v2',
            refreshToken: 'ref-v2',
            expiresAt: fixedNow.add(const Duration(minutes: 25)),
          );
        },
      )..markActiveSessionForTest(initial);

      final rotated = await refresher.refreshSerialized();

      expect(rotated.accessToken, 'acc-v2');
      expect(rotated.refreshToken, 'ref-v2');
      expect(refresher.sessionState, InMemorySessionState.active);
      expect(refresher.currentAccessToken, 'acc-v2');
      expect(storage.tokens?.refreshToken, 'ref-v2');
    });

    test('11 & 12. Cold-start restoration refresh works but keeps session in restoring until GET /context and role validation complete', () async {
      final expired = TokenData(
        accessToken: 'acc-expired',
        refreshToken: 'ref-valid',
        expiresAt: fixedNow.subtract(const Duration(minutes: 5)),
      );
      final storage = _TrackingStorage(initialTokens: expired);
      var executorCalls = 0;
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (refreshToken) async {
          executorCalls++;
          expect(refreshToken, 'ref-valid');
          return TokenData(
            accessToken: 'acc-refreshed',
            refreshToken: 'ref-rotated',
            expiresAt: fixedNow.add(const Duration(minutes: 15)),
          );
        },
      );

      final config = _prodConfig();
      late InMemorySessionState stateDuringContext;
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          stateDuringContext = refresher.sessionState;
          expect(options.path, '/context');
          expect(options.headers['Authorization'], 'Bearer acc-refreshed');
          return _jsonResponse(200, _contextEnvelope(role: 'cashier'));
        }),
      );

      // Direct step check: begin restoration -> refreshSerialized() -> still restoring.
      refresher.beginSessionRestoration(expired, expectedGeneration: 0);
      final rotated = await refresher.refreshSerialized();
      expect(executorCalls, 1);
      expect(rotated.accessToken, 'acc-refreshed');
      expect(refresher.sessionState, InMemorySessionState.restoring);
      expect(refresher.hasActiveSession, isFalse);

      // Unrelated protected endpoint must still be rejected before context validation.
      await expectLater(
        () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.code,
            'code',
            'session_restoring',
          ),
        ),
      );

      // Reset to fresh uninitialized cold-start storage and run full initializeSession().
      storage.tokens = expired;
      final fullStorage = _TrackingStorage(initialTokens: expired);
      var fullExecCalls = 0;
      final fullRefresher = AuthTokenRefresher(
        storage: fullStorage,
        executor: (_) async {
          fullExecCalls++;
          return TokenData(
            accessToken: 'acc-refreshed',
            refreshToken: 'ref-rotated',
            expiresAt: fixedNow.add(const Duration(minutes: 15)),
          );
        },
      );
      final fullClient = ApiClient(
        config: config,
        storage: fullStorage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: fullRefresher,
        dioOverride: _stubDio(config, (options) async {
          stateDuringContext = fullRefresher.sessionState;
          expect(options.headers['Authorization'], 'Bearer acc-refreshed');
          return _jsonResponse(200, _contextEnvelope(role: 'cashier'));
        }),
      );
      final fullContainer = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          clockProvider.overrideWithValue(() => fixedNow),
          secureStorageProvider.overrideWithValue(fullStorage),
          authTokenRefresherProvider.overrideWithValue(fullRefresher),
          apiClientProvider.overrideWithValue(fullClient),
        ],
      );
      addTearDown(fullContainer.dispose);

      await fullContainer.read(authControllerProvider.notifier).initializeSession();

      expect(fullExecCalls, 1);
      expect(stateDuringContext, InMemorySessionState.restoring);
      expect(fullRefresher.sessionState, InMemorySessionState.active);
      expect(
        fullContainer.read(authControllerProvider).role,
        FoundationUserRole.cashier,
      );
    });

    test('13. Concurrent refreshSerialized() calls remain strictly single-flight', () async {
      final initial = TokenData(
        accessToken: 'acc-1',
        refreshToken: 'ref-1',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final storage = _TrackingStorage(initialTokens: initial);
      var execCalls = 0;
      final releaseRefresh = Completer<TokenData>();

      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) {
          execCalls++;
          return releaseRefresh.future;
        },
      )..markActiveSessionForTest(initial);

      final futures = List<Future<TokenData>>.generate(
        5,
        (_) => refresher.refreshSerialized(),
      );
      releaseRefresh.complete(
        TokenData(
          accessToken: 'acc-2',
          refreshToken: 'ref-2',
          expiresAt: fixedNow.add(const Duration(minutes: 20)),
        ),
      );

      final results = await Future.wait(futures);
      expect(execCalls, 1);
      expect(results.every((t) => t.accessToken == 'acc-2'), isTrue);
      expect(storage.tokens?.refreshToken, 'ref-2');
    });

    test('14. Logout during in-flight refresh cannot resurrect stale tokens', () async {
      final persistEntered = Completer<void>();
      final releasePersist = Completer<void>();
      final initial = TokenData(
        accessToken: 'acc-old',
        refreshToken: 'ref-old',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final storage = _TrackingStorage(
        initialTokens: initial,
        onReplace: (next) async {
          if (next.accessToken == 'acc-stale-rotated') {
            persistEntered.complete();
            await releasePersist.future;
          }
        },
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => TokenData(
          accessToken: 'acc-stale-rotated',
          refreshToken: 'ref-stale-rotated',
          expiresAt: fixedNow.add(const Duration(minutes: 20)),
        ),
      )..markActiveSessionForTest(initial);

      final config = _prodConfig();
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(
          config,
          (_) async => _jsonResponse(200, <String, dynamic>{}),
        ),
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

      final refreshFuture = refresher.refreshSerialized();
      await persistEntered.future;

      await container.read(authControllerProvider.notifier).logout();
      expect(refresher.sessionState, InMemorySessionState.invalidated);
      expect(storage.tokens, isNull);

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
      expect(storage.tokens, isNull);
      expect(
        container.read(authControllerProvider).status,
        AuthStatus.unauthenticated,
      );
    });

    test('15. Newer login cannot be overwritten by an older delayed refresh', () async {
      final refreshEntered = Completer<void>();
      final releaseOldRefresh = Completer<TokenData>();
      final initial = TokenData(
        accessToken: 'acc-user-a',
        refreshToken: 'ref-user-a',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final storage = _TrackingStorage(initialTokens: initial);
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) {
          if (!refreshEntered.isCompleted) {
            refreshEntered.complete();
          }
          return releaseOldRefresh.future;
        },
      )..markActiveSessionForTest(initial);

      final oldRefreshFuture = refresher.refreshSerialized();
      await refreshEntered.future;

      final newLoginTokens = TokenData(
        accessToken: 'acc-user-b',
        refreshToken: 'ref-user-b',
        expiresAt: fixedNow.add(const Duration(minutes: 30)),
      );
      await refresher.establishSessionTokens(newLoginTokens);
      expect(refresher.sessionState, InMemorySessionState.active);
      expect(storage.tokens?.accessToken, 'acc-user-b');

      releaseOldRefresh.complete(
        TokenData(
          accessToken: 'acc-user-a-rotated',
          refreshToken: 'ref-user-a-rotated',
          expiresAt: fixedNow.add(const Duration(minutes: 25)),
        ),
      );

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
      expect(refresher.sessionState, InMemorySessionState.active);
      expect(storage.tokens?.accessToken, 'acc-user-b');
      expect(storage.tokens?.refreshToken, 'ref-user-b');
    });
  });
}
