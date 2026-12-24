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
    this.onReplace,
  }) : tokens = initialTokens;

  TokenData? tokens;
  int readCalls = 0;
  final Future<void> Function(TokenData tokens)? onReplace;

  @override
  Future<TokenData?> readTokens() async {
    readCalls++;
    return tokens;
  }

  @override
  Future<void> replaceTokensAtomically(TokenData next) async {
    await onReplace?.call(next);
    tokens = next;
  }

  @override
  Future<void> clearTokens() async {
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

ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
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

Map<String, dynamic> _contextEnvelope({
  required Map<String, dynamic> user,
  List<String> permissions = const <String>[],
  List<Map<String, dynamic>> stores = const <Map<String, dynamic>>[],
  int? activeStoreId,
}) {
  return <String, dynamic>{
    'success': true,
    'data': <String, dynamic>{
      'user': user,
      'business': <String, dynamic>{'id': 341, 'name': 'Test Business'},
      'permissions': permissions,
      'stores': stores,
      'active_store_id': activeStoreId,
    },
    'meta': <String, dynamic>{
      'request_id': '0123456789abcdef0123456789abcdef',
    },
  };
}

void main() {
  final fixedNow = DateTime.utc(2026, 12, 13, 6, 0);

  group('S07 — Fail-Closed Session Readiness Gate', () {
    test('1 & 2. Protected requests are rejected when session is uninitialized or invalidated without reading tokens', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage(
        initialTokens: TokenData(
          accessToken: 'stored-stale-or-unvalidated',
          refreshToken: 'stored-ref',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        ),
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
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

      // 1. Uninitialized state blocks /warrants, /me, AND /context.
      expect(refresher.sessionState, InMemorySessionState.uninitialized);
      for (final path in ['/warrants', '/me', '/context', '/dashboard']) {
        await expectLater(
          () => client.request<void>(path, method: 'GET', parser: (_) {}),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_not_ready',
            ),
          ),
        );
      }
      expect(storage.readCalls, 0);
      expect(httpCalls, 0);

      // 2. Invalidated state blocks all protected endpoints without reading tokens.
      refresher.invalidateSession();
      expect(refresher.sessionState, InMemorySessionState.invalidated);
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

    test('3 & 4. During restoration, only GET /context is permitted; unrelated protected endpoints are rejected', () async {
      final config = _prodConfig();
      final tokens = TokenData(
        accessToken: 'acc-bootstrap',
        refreshToken: 'ref-bootstrap',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );
      final storage = _TrackingStorage(initialTokens: tokens);
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: (_) async => throw StateError('Unused'),
      );
      final seenPaths = <String>[];
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          seenPaths.add(options.path);
          return _jsonResponse(
            200,
            _contextEnvelope(
              user: <String, dynamic>{'id': 1, 'role': 'business_owner'},
            ),
          );
        }),
      );

      refresher.beginSessionRestoration(
        tokens,
        expectedGeneration: refresher.sessionGeneration,
      );
      expect(refresher.sessionState, InMemorySessionState.restoring);

      // Unrelated protected endpoints rejected without hitting transport.
      for (final path in ['/warrants', '/dashboard', '/me', '/sales']) {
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
      await expectLater(
        () => client.request<void>(
          '/warrants',
          method: 'POST',
          idempotencyKey: IdempotencyKeyGenerator().generateUuidV4(),
          data: const <String, dynamic>{'test': true},
          parser: (_) {},
        ),
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.code,
            'code',
            'session_restoring',
          ),
        ),
      );
      expect(seenPaths, isEmpty);

      // Authorized bootstrap GET /context succeeds.
      await client.request<void>('/context', method: 'GET', parser: (_) {});
      expect(seenPaths, ['/context']);
    });

    test('5 & 6. Successful context validation activates session; failed context validation never activates session', () async {
      final config = _prodConfig();
      final tokens = TokenData(
        accessToken: 'acc-valid',
        refreshToken: 'ref-valid',
        expiresAt: fixedNow.add(const Duration(minutes: 10)),
      );

      // Failure case (403 on /context) -> never activates, /warrants remains blocked.
      final storageFail = _TrackingStorage(initialTokens: tokens);
      final refresherFail = AuthTokenRefresher(
        storage: storageFail,
        executor: (_) async => throw StateError('Unused'),
      );
      final clientFail = ApiClient(
        config: config,
        storage: storageFail,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresherFail,
        dioOverride: _stubDio(config, (_) async {
          return _jsonResponse(403, <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{'code': 'forbidden', 'message': 'Forbidden'},
            'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
          });
        }),
      );
      final containerFail = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          clockProvider.overrideWithValue(() => fixedNow),
          secureStorageProvider.overrideWithValue(storageFail),
          authTokenRefresherProvider.overrideWithValue(refresherFail),
          apiClientProvider.overrideWithValue(clientFail),
        ],
      );
      addTearDown(containerFail.dispose);

      await containerFail.read(authControllerProvider.notifier).initializeSession();
      expect(containerFail.read(authControllerProvider).isAuthenticated, isFalse);
      expect(refresherFail.hasActiveSession, isFalse);
      expect(refresherFail.sessionState, isNot(InMemorySessionState.active));
      await expectLater(
        () => clientFail.request<void>('/warrants', method: 'GET', parser: (_) {}),
        throwsA(isA<UnauthorizedException>()),
      );

      // Success case -> activates session and allows /warrants.
      final storageOk = _TrackingStorage(initialTokens: tokens);
      final refresherOk = AuthTokenRefresher(
        storage: storageOk,
        executor: (_) async => throw StateError('Unused'),
      );
      final seenOkPaths = <String>[];
      final clientOk = ApiClient(
        config: config,
        storage: storageOk,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresherOk,
        dioOverride: _stubDio(config, (options) async {
          seenOkPaths.add(options.path);
          if (options.path == '/context') {
            return _jsonResponse(
              200,
              _contextEnvelope(
                user: <String, dynamic>{'id': 1, 'role': 'owner'},
              ),
            );
          }
          return _jsonResponse(200, <String, dynamic>{'success': true});
        }),
      );
      final containerOk = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          clockProvider.overrideWithValue(() => fixedNow),
          secureStorageProvider.overrideWithValue(storageOk),
          authTokenRefresherProvider.overrideWithValue(refresherOk),
          apiClientProvider.overrideWithValue(clientOk),
        ],
      );
      addTearDown(containerOk.dispose);

      await containerOk.read(authControllerProvider.notifier).initializeSession();
      expect(refresherOk.sessionState, InMemorySessionState.active);
      expect(refresherOk.hasActiveSession, isTrue);

      await clientOk.request<void>('/warrants', method: 'GET', parser: (_) {});
      expect(seenOkPaths, ['/context', '/warrants']);
    });

    test('7 & 8. Expired-token restoration uses isolated refresh executor and stays restoring (not active) until /context completes', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage(
        initialTokens: TokenData(
          accessToken: 'acc-expired',
          refreshToken: 'ref-old',
          expiresAt: fixedNow.subtract(const Duration(minutes: 2)),
        ),
      );

      var refreshExecutorCalls = 0;
      final refreshDio = _stubDio(config, (options) async {
        refreshExecutorCalls++;
        expect(options.path, '/auth/refresh');
        expect(options.headers.containsKey('Authorization'), isFalse);
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'access_token': 'acc-rotated',
            'refresh_token': 'ref-rotated',
            'expires_at': '2026-12-13T18:00:00Z',
          },
          'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
        });
      });

      final refreshExecutor = DioAuthRefreshExecutor(
        config: config,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        dioOverride: refreshDio,
      );
      final refresher = AuthTokenRefresher(
        storage: storage,
        executor: refreshExecutor.call,
      );

      late InMemorySessionState stateSeenDuringContext;
      var failContext = true;
      final client = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher,
        dioOverride: _stubDio(config, (options) async {
          if (options.path == '/context') {
            stateSeenDuringContext = refresher.sessionState;
            expect(options.headers['Authorization'], 'Bearer acc-rotated');
            if (failContext) {
              return _jsonResponse(200, _contextEnvelope(user: <String, dynamic>{'role': 'unknown'}));
            }
            return _jsonResponse(
              200,
              _contextEnvelope(user: <String, dynamic>{'id': 2, 'role': 'cashier'}),
            );
          }
          return _jsonResponse(404, <String, dynamic>{});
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

      // Even though isolated refresh succeeded, invalid role keeps session non-active!
      await container.read(authControllerProvider.notifier).initializeSession();
      expect(refreshExecutorCalls, 1);
      expect(stateSeenDuringContext, InMemorySessionState.restoring);
      expect(refresher.hasActiveSession, isFalse);
      expect(refresher.sessionState, InMemorySessionState.invalidated);

      // Reset for valid /context after expired refresh.
      storage.tokens = TokenData(
        accessToken: 'acc-expired-2',
        refreshToken: 'ref-old-2',
        expiresAt: fixedNow.subtract(const Duration(minutes: 2)),
      );
      failContext = false;
      final refresher2 = AuthTokenRefresher(
        storage: storage,
        executor: refreshExecutor.call,
      );
      late InMemorySessionState stateBeforeContext2;
      final client2 = ApiClient(
        config: config,
        storage: storage,
        logger: AppLogger(enabled: false),
        idGenerator: IdempotencyKeyGenerator(),
        tokenRefresher: refresher2,
        dioOverride: _stubDio(config, (options) async {
          stateBeforeContext2 = refresher2.sessionState;
          return _jsonResponse(
            200,
            _contextEnvelope(user: <String, dynamic>{'id': 2, 'role': 'cashier'}),
          );
        }),
      );
      final container2 = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          clockProvider.overrideWithValue(() => fixedNow),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher2),
          apiClientProvider.overrideWithValue(client2),
        ],
      );
      addTearDown(container2.dispose);

      await container2.read(authControllerProvider.notifier).initializeSession();
      expect(refreshExecutorCalls, 2);
      expect(stateBeforeContext2, InMemorySessionState.restoring);
      expect(refresher2.sessionState, InMemorySessionState.active);
      expect(container2.read(authControllerProvider).isAuthenticated, isTrue);
    });

    test('login holds protected requests disabled while token persistence is pending', () async {
      final config = _prodConfig();
      final persistEntered = Completer<void>();
      final releasePersist = Completer<void>();
      final storage = _TrackingStorage(
        onReplace: (_) async {
          if (!persistEntered.isCompleted) persistEntered.complete();
          await releasePersist.future;
        },
      );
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
            return _jsonResponse(200, <String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'access_token': 'acc-new',
                'refresh_token': 'ref-new',
                'expires_at': '2026-12-13T18:00:00Z',
                'user': <String, dynamic>{'id': 1, 'role': 'owner'},
                'business': <String, dynamic>{'id': 1, 'name': 'Shop'},
                'permissions': <String>[],
                'stores': <Map<String, dynamic>>[],
                'active_store_id': null,
              },
              'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
            });
          }
          if (options.path == '/context') {
            return _jsonResponse(
              200,
              _contextEnvelope(user: <String, dynamic>{'id': 1, 'role': 'owner'}),
            );
          }
          return _jsonResponse(200, <String, dynamic>{'success': true});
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

      final loginFuture = container
          .read(authControllerProvider.notifier)
          .submitLoginAttempt(phone: '255712345678', password: 'password123');
      await persistEntered.future;

      // While token persistence is still pending, protected requests MUST fail closed!
      expect(refresher.hasActiveSession, isFalse);
      await expectLater(
        () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
        throwsA(isA<UnauthorizedException>()),
      );

      releasePersist.complete();
      await loginFuture;

      expect(refresher.hasActiveSession, isTrue);
      await client.request<void>('/warrants', method: 'GET', parser: (_) {});
    });

    test('12. New login cannot be overwritten by delayed restoration', () async {
      final config = _prodConfig();
      final storage = _TrackingStorage(
        initialTokens: TokenData(
          accessToken: 'acc-old-restored',
          refreshToken: 'ref-old-restored',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        ),
      );
      final contextStarted = Completer<void>();
      final releaseOldContext = Completer<ResponseBody>();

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
            if (options.headers['Authorization'] == 'Bearer acc-new-login') {
              return Future<ResponseBody>.value(
                _jsonResponse(
                  200,
                  _contextEnvelope(
                    user: <String, dynamic>{'id': 50, 'role': 'business_owner'},
                    permissions: <String>['owner_perm'],
                  ),
                ),
              );
            }
            if (!contextStarted.isCompleted) contextStarted.complete();
            return releaseOldContext.future;
          }
          if (options.path == '/auth/login') {
            return Future<ResponseBody>.value(
              _jsonResponse(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'access_token': 'acc-new-login',
                  'refresh_token': 'ref-new-login',
                  'expires_at': '2026-12-13T18:00:00Z',
                  'user': <String, dynamic>{'id': 50, 'role': 'business_owner'},
                  'business': <String, dynamic>{'id': 341, 'name': 'New Co'},
                  'permissions': <String>['owner_perm'],
                  'stores': <Map<String, dynamic>>[],
                  'active_store_id': null,
                },
                'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
              }),
            );
          }
          return Future<ResponseBody>.value(_jsonResponse(404, <String, dynamic>{}));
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

      // Start cold-start restoration -> pauses on GET /context.
      final restoreFuture =
          container.read(authControllerProvider.notifier).initializeSession();
      await contextStarted.future;

      // New Owner login succeeds while old restoration is still in flight.
      await container.read(authControllerProvider.notifier).submitLoginAttempt(
            phone: '255712345678',
            password: 'password123',
          );
      expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      expect(container.read(authControllerProvider).role, FoundationUserRole.businessOwner);
      expect(storage.tokens?.accessToken, 'acc-new-login');

      // Delayed old restoration completes with Cashier payload -> must be ignored!
      releaseOldContext.complete(
        _jsonResponse(
          200,
          _contextEnvelope(user: <String, dynamic>{'id': 9, 'role': 'cashier'}),
        ),
      );
      await restoreFuture;

      expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      expect(container.read(authControllerProvider).role, FoundationUserRole.businessOwner);
      expect(storage.tokens?.accessToken, 'acc-new-login');
      expect(refresher.hasActiveSession, isTrue);
    });
  });

  group('S08 & Context Parsing Hardening — Strict Role Contract & Validation', () {
    test('13 & 14. Unknown roles and unconfirmed employee role fail closed without granting either shell', () async {
      final config = _prodConfig();
      for (final roleValue in <Object?>['employee', 'manager', 'superadmin', '', null, 123]) {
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
            return _jsonResponse(200, <String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'access_token': 'acc-role',
                'refresh_token': 'ref-role',
                'expires_at': '2026-12-13T18:00:00Z',
                'user': <String, dynamic>{
                  'id': 88,
                  'name': 'Account',
                  'role': ?roleValue,
                },
                'business': <String, dynamic>{'id': 1, 'name': 'Biz'},
                'permissions': <String>[],
                'stores': <Map<String, dynamic>>[],
                'active_store_id': null,
              },
              'meta': <String, dynamic>{'request_id': '0123456789abcdef0123456789abcdef'},
            });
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
        await container.read(authControllerProvider.notifier).submitLoginAttempt(
              phone: '255712345678',
              password: 'password123',
            );

        final state = container.read(authControllerProvider);
        expect(
          state.isAuthenticated,
          isFalse,
          reason: 'Role "$roleValue" must fail closed',
        );
        expect(state.failureKind, AuthFailureKind.configuration);
        expect(refresher.hasActiveSession, isFalse);
        expect(storage.tokens, isNull);
        container.dispose();
      }
    });

    test('15. Malformed permissions, store entries, active_store_id, user, and business fail safely', () {
      // Malformed permissions.
      expect(
        () => UserContext.fromJson(<String, dynamic>{'permissions': 'admin'}),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{
          'permissions': <Object?>[123],
        }),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{
          'permissions': <Object?>[{'admin': true}],
        }),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{
          'permissions': <Object?>[''],
        }),
        throwsFormatException,
      );

      // Malformed stores & StoreSummary (no silent id=0 or empty name!).
      expect(
        () => UserContext.fromJson(<String, dynamic>{'stores': 'not-a-list'}),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{
          'stores': <Object?>['bad-item'],
        }),
        throwsFormatException,
      );
      expect(
        () => StoreSummary.fromJson(<String, dynamic>{'name': 'Main'}),
        throwsFormatException,
      );
      expect(
        () => StoreSummary.fromJson(<String, dynamic>{'id': 0, 'name': 'Main'}),
        throwsFormatException,
      );
      expect(
        () => StoreSummary.fromJson(<String, dynamic>{'id': 'bad', 'name': 'Main'}),
        throwsFormatException,
      );
      expect(
        () => StoreSummary.fromJson(<String, dynamic>{'id': 1, 'name': ''}),
        throwsFormatException,
      );
      expect(
        () => StoreSummary.fromJson(<String, dynamic>{'id': 1, 'name': 42}),
        throwsFormatException,
      );

      // Malformed user, business, active_store_id.
      expect(
        () => UserContext.fromJson(<String, dynamic>{'user': 'invalid'}),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{'business': <int>[1]}),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{'active_store_id': 0}),
        throwsFormatException,
      );
      expect(
        () => UserContext.fromJson(<String, dynamic>{'active_store_id': 'bad'}),
        throwsFormatException,
      );

      // Optional fields omitted + unknown extra fields preserved safely.
      final validMinimal = UserContext.fromJson(<String, dynamic>{
        'custom_entitlement': true,
      });
      expect(validMinimal.permissions, isEmpty);
      expect(validMinimal.stores, isEmpty);
      expect(validMinimal.activeStoreId, isNull);
      expect(validMinimal.extra['custom_entitlement'], isTrue);
    });
  });
}
