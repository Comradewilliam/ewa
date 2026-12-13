import 'dart:async';
import 'dart:convert';
import 'dart:io';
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
    this.throwOnClear = false,
    this.onClear,
  }) : tokens = initialTokens;

  TokenData? tokens;
  bool throwOnClear;
  int readCalls = 0;
  int clearCalls = 0;
  final Future<void> Function()? onClear;

  @override
  Future<TokenData?> readTokens() async {
    readCalls++;
    return tokens;
  }

  @override
  Future<void> replaceTokensAtomically(TokenData next) async {
    tokens = next;
  }

  @override
  Future<void> clearTokens() async {
    clearCalls++;
    await onClear?.call();
    if (throwOnClear) {
      throw const StorageException(message: 'Keystore delete failed');
    }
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

ResponseBody _redirectResponse(int status, String location) {
  return ResponseBody.fromString(
    '',
    status,
    headers: <String, List<String>>{
      'location': <String>[location],
    },
  );
}

ResponseBody _jsonResponse(int statusCode, Object body) {
  return ResponseBody.fromString(
    body is String ? body : jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

AppConfig _httpsConfig({
  String baseUrl = 'https://ewarrant.co.tz/api/v1',
}) {
  return AppConfig(
    environment: AppEnvironment.staging,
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
  Future<ResponseBody> Function(RequestOptions) handler,
) {
  final dio = Dio(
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
  );
  dio.httpClientAdapter = _StubAdapter(handler);
  return dio;
}

void main() {
  group('S-05 — Secure HTTP Redirect Handling', () {
    test(
      'explicitly disables automatic redirects and rejects cross-domain, subdomain, outside-prefix, and downgrade 302 redirects without forwarding credentials',
      () async {
        final config = _httpsConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'secret-bearer-token',
            refreshToken: 'secret-refresh-token',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );

        final destinations = <String, String>{
          'different domain': 'https://evil.com/steal',
          'eWarrant subdomain': 'https://sub.ewarrant.co.tz/api/v1/warrants',
          'same host outside /api/v1': 'https://ewarrant.co.tz/admin/secrets',
          'HTTPS-to-HTTP downgrade': 'http://ewarrant.co.tz/api/v1/warrants',
        };

        for (final entry in destinations.entries) {
          final seenRequestUrls = <Uri>[];
          late RequestOptions capturedInitialOptions;

          final client = ApiClient(
            config: config,
            storage: storage,
            logger: AppLogger(enabled: false),
            idGenerator: IdempotencyKeyGenerator(),
            tokenRefresher: AuthTokenRefresher(
              storage: storage,
              executor: (_) async => throw StateError('Unused'),
            )..markActiveSessionForTest(storage.tokens!),
            dioOverride: _buildStubDio(config, (options) async {
              capturedInitialOptions = options;
              seenRequestUrls.add(options.uri);
              return _redirectResponse(302, entry.value);
            }),
          );

          await expectLater(
            () => client.request<void>(
              '/warrants',
              method: 'GET',
              allowSameOriginRedirect: true,
              parser: (_) {},
            ),
            throwsA(isA<ValidationException>()),
            reason: 'Redirect to ${entry.key} must be rejected',
          );

          expect(capturedInitialOptions.followRedirects, isFalse);
          expect(capturedInitialOptions.maxRedirects, 0);
          expect(seenRequestUrls.length, 1);
          expect(seenRequestUrls.single.host, 'ewarrant.co.tz');
          expect(seenRequestUrls.single.path, '/api/v1/warrants');
        }
      },
    );

    test(
      'rejects same-origin /api/v1 302 by default and validates manual hops with loop limit when explicitly enabled',
      () async {
        final config = _httpsConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );

        var hits = 0;
        final seenPaths = <String>[];
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: AuthTokenRefresher(
            storage: storage,
            executor: (_) async => throw StateError('Unused'),
          )..markActiveSessionForTest(storage.tokens!),
          dioOverride: _buildStubDio(config, (options) async {
            hits++;
            seenPaths.add(options.uri.path);
            if (options.uri.path == '/api/v1/warrants-legacy') {
              return _redirectResponse(302, '/api/v1/warrants');
            }
            if (options.uri.path == '/api/v1/loop-a') {
              return _redirectResponse(302, '/api/v1/loop-b');
            }
            if (options.uri.path == '/api/v1/loop-b') {
              return _redirectResponse(302, '/api/v1/loop-c');
            }
            if (options.uri.path == '/api/v1/loop-c') {
              return _redirectResponse(302, '/api/v1/loop-d');
            }
            return _jsonResponse(200, <String, dynamic>{
              'success': true,
              'data': <String, dynamic>{'ok': true},
            });
          }),
        );

        // Default behavior: unexpected 3xx is rejected even inside /api/v1.
        await expectLater(
          () => client.request<void>(
            '/warrants-legacy',
            method: 'GET',
            parser: (_) {},
          ),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.code,
              'code',
              'unexpected_redirect_rejected',
            ),
          ),
        );
        expect(hits, 1);

        // Explicit safe GET manual redirect succeeds for same-origin /api/v1 path.
        hits = 0;
        seenPaths.clear();
        final ok = await client.request<bool>(
          '/warrants-legacy',
          method: 'GET',
          allowSameOriginRedirect: true,
          parser: (r) => (r! as Map)['data']['ok'] as bool,
        );
        expect(ok, isTrue);
        expect(seenPaths, ['/api/v1/warrants-legacy', '/api/v1/warrants']);

        // Exceeding maxManualRedirects (2) rejects cleanly to prevent loops.
        await expectLater(
          () => client.request<void>(
            '/loop-a',
            method: 'GET',
            allowSameOriginRedirect: true,
            parser: (_) {},
          ),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.code,
              'code',
              'redirect_loop_rejected',
            ),
          ),
        );
      },
    );

    test(
      'DioAuthRefreshExecutor disables redirects and rejects any 302 responses',
      () async {
        final config = _httpsConfig();
        const cases = <String>[
          'https://evil.com/steal-refresh',
          'https://sub.ewarrant.co.tz/api/v1/auth/refresh',
          'http://ewarrant.co.tz/api/v1/auth/refresh',
          'https://ewarrant.co.tz/api/v1/auth/refresh-v2',
        ];

        for (final target in cases) {
          late RequestOptions capturedOptions;
          final executor = DioAuthRefreshExecutor(
            config: config,
            logger: AppLogger(enabled: false),
            idGenerator: IdempotencyKeyGenerator(),
            dioOverride: _buildStubDio(config, (options) async {
              capturedOptions = options;
              return _redirectResponse(302, target);
            }),
          );

          await expectLater(
            () => executor.call('ref-token'),
            throwsA(isA<ValidationException>()),
            reason: 'Refresh redirect to $target must be rejected',
          );
          expect(capturedOptions.followRedirects, isFalse);
          expect(capturedOptions.maxRedirects, 0);
        }
      },
    );

    test(
      'real Dio IOHttpClientAdapter against local loopback HttpServer does not auto-follow 302 or leak Authorization',
      () async {
        var targetServerHits = 0;
        final targetServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        targetServer.listen((HttpRequest req) async {
          targetServerHits++;
          req.response.statusCode = HttpStatus.ok;
          await req.response.close();
        });

        final apiServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        apiServer.listen((HttpRequest req) async {
          req.response.statusCode = HttpStatus.found;
          req.response.headers.set(
            'location',
            'http://127.0.0.1:${targetServer.port}/api/v1/hijack',
          );
          await req.response.close();
        });

        addTearDown(() async {
          await apiServer.close(force: true);
          await targetServer.close(force: true);
        });

        final config = _httpsConfig(
          baseUrl: 'http://127.0.0.1:${apiServer.port}/api/v1',
        );
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'real-io-secret-token',
            refreshToken: 'real-io-refresh',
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
        );

        await expectLater(
          () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.code,
              'code',
              'unsafe_redirect_destination',
            ),
          ),
        );
        expect(targetServerHits, 0);
      },
    );
  });

  group('S-06 — Safe Logout When Cleanup Fails & In-Memory Session Validity', () {
    test(
      'logout when clearTokens succeeds invalidates session in memory and transitions to unauthenticated',
      () async {
        final config = _httpsConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );
        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(authControllerProvider.notifier)
            .enterMockShell(FoundationUserRole.businessOwner);
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);

        await container.read(authControllerProvider.notifier).logout();

        expect(storage.tokens, isNull);
        expect(refresher.isSessionInvalidated, isTrue);
        expect(refresher.hasActiveSession, isFalse);
        expect(
          container.read(authControllerProvider).status,
          AuthStatus.unauthenticated,
        );
      },
    );

    test(
      'logout when clearTokens throws StorageException leaves authenticated UI immediately, surfaces storage failure, and refuses stale tokens on ApiClient',
      () async {
        final config = _httpsConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'stale-leftover-token',
            refreshToken: 'stale-leftover-refresh',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
          throwOnClear: true,
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Should never execute refresh'),
        );
        var httpCalls = 0;
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (_) async {
            httpCalls++;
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

        container
            .read(authControllerProvider.notifier)
            .enterMockShell(FoundationUserRole.businessOwner);

        final observedStatuses = <AuthStatus>[];
        container.listen<AuthState>(
          authControllerProvider,
          (_, next) => observedStatuses.add(next.status),
        );

        await container.read(authControllerProvider.notifier).logout();

        final authState = container.read(authControllerProvider);
        expect(observedStatuses.first, isNot(AuthStatus.authenticated));
        expect(authState.isAuthenticated, isFalse);
        expect(authState.status, AuthStatus.error);
        expect(authState.failureKind, AuthFailureKind.storage);
        expect(authState.errorMessage, contains('failed to remove stored credentials'));
        expect(refresher.hasActiveSession, isFalse);
        expect(refresher.isSessionInvalidated, isTrue);
        // Stale tokens remain in storage because delete failed.
        expect(storage.tokens?.accessToken, 'stale-leftover-token');

        // ApiClient must NOT read or use those stale stored tokens!
        final readsBefore = storage.readCalls;
        await expectLater(
          () => client.request<void>('/me', method: 'GET', parser: (_) {}),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );
        expect(storage.readCalls, readsBefore);
        expect(httpCalls, 0);
      },
    );

    test(
      'definitive refresh 401 followed by failed clearTokens marks session inactive in memory and blocks subsequent ApiClient and refresh calls',
      () async {
        final config = _httpsConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'stale-access',
            refreshToken: 'stale-refresh',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
          throwOnClear: true,
        );
        var refreshExecs = 0;
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async {
            refreshExecs++;
            throw const UnauthorizedException(
              code: 'refresh_revoked',
              message: 'Refresh revoked',
            );
          },
        )..markActiveSessionForTest(storage.tokens!);
        var protectedCalls = 0;
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (_) async {
            protectedCalls++;
            return _jsonResponse(401, <String, dynamic>{
              'success': false,
              'error': <String, dynamic>{
                'code': 'token_expired',
                'message': 'Expired',
              },
              'meta': <String, dynamic>{
                'request_id': '0123456789abcdef0123456789abcdef',
              },
            });
          }),
        );

        await expectLater(
          () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
          throwsA(
            isA<StorageException>().having(
              (e) => e.code,
              'code',
              'session_cleanup_failed',
            ),
          ),
        );

        expect(refresher.isSessionInvalidated, isTrue);
        expect(refresher.hasActiveSession, isFalse);
        expect(storage.tokens?.accessToken, 'stale-access');

        // Subsequent protected API calls and refresh attempts must refuse stale tokens.
        await expectLater(
          () => client.request<void>('/me', method: 'GET', parser: (_) {}),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );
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
        expect(protectedCalls, 1);
        expect(refreshExecs, 1);
      },
    );

    test(
      'delayed logout completion cannot clear or overwrite a newer authenticated session',
      () async {
        final clearEntered = Completer<void>();
        final releaseClear = Completer<void>();
        var clearAttempt = 0;

        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-old',
            refreshToken: 'ref-old',
            expiresAt: DateTime.utc(2026, 12, 12, 16),
          ),
          onClear: () async {
            clearAttempt++;
            if (clearAttempt == 1) {
              clearEntered.complete();
              await releaseClear.future;
            }
          },
        );
        final config = _httpsConfig();
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );
        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(authControllerProvider.notifier)
            .enterMockShell(FoundationUserRole.businessOwner);

        final delayedLogout =
            container.read(authControllerProvider.notifier).logout();
        await clearEntered.future;

        // UI is already out of authenticated state immediately when logout begins.
        expect(container.read(authControllerProvider).isAuthenticated, isFalse);

        // New login starts and persists tokens before delayed old logout finishes.
        final newTokens = TokenData(
          accessToken: 'acc-new-session',
          refreshToken: 'ref-new-session',
          expiresAt: DateTime.utc(2026, 12, 12, 18),
        );
        await refresher.establishSessionTokens(newTokens);
        container
            .read(authControllerProvider.notifier)
            .enterMockShell(FoundationUserRole.cashier);

        // Delayed old logout resumes -> must preserve new session & Cashier auth state.
        releaseClear.complete();
        await delayedLogout;

        expect(storage.tokens?.accessToken, 'acc-new-session');
        expect(storage.tokens?.refreshToken, 'ref-new-session');
        expect(refresher.hasActiveSession, isTrue);
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);
        expect(
          container.read(authControllerProvider).role,
          FoundationUserRole.cashier,
        );
      },
    );

    test(
      'session restoration uses restoring state for GET /context before activating session',
      () async {
        final fixedNow = DateTime.utc(2026, 12, 12, 12);
        final config = _httpsConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-restored',
            refreshToken: 'ref-restored',
            expiresAt: fixedNow.add(const Duration(minutes: 10)),
          ),
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );

        var sessionStateDuringContext = InMemorySessionState.uninitialized;
        var sessionWasActiveBeforeContext = true;
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: _buildStubDio(config, (options) async {
            if (options.path == '/context') {
              sessionStateDuringContext = refresher.sessionState;
              sessionWasActiveBeforeContext = refresher.hasActiveSession;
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

        expect(refresher.sessionState, InMemorySessionState.uninitialized);
        expect(refresher.hasActiveSession, isFalse);
        await container.read(authControllerProvider.notifier).initializeSession();

        expect(sessionStateDuringContext, InMemorySessionState.restoring);
        expect(sessionWasActiveBeforeContext, isFalse);
        expect(refresher.sessionState, InMemorySessionState.active);
        expect(refresher.hasActiveSession, isTrue);
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      },
    );
  });
}
