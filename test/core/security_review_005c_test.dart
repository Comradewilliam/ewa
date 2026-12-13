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
    this.throwOnClear = false,
    this.throwOnRead = false,
    this.onReplace,
    this.onClear,
  }) : tokens = initialTokens;

  TokenData? tokens;
  bool throwOnClear;
  bool throwOnRead;
  int readCalls = 0;
  int replaceCalls = 0;
  int clearCalls = 0;

  final Future<void> Function(TokenData tokens)? onReplace;
  final Future<void> Function()? onClear;

  @override
  Future<TokenData?> readTokens() async {
    readCalls++;
    if (throwOnRead) {
      throw const StorageException();
    }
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

ResponseBody _jsonResponse(int statusCode, Object body) {
  return ResponseBody.fromString(
    body is String ? body : jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

AppConfig _testConfig({
  String baseUrl = 'https://staging.invalid/api/v1',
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
  group('S-01 — Restrict API Request Destinations', () {
    test(
      'rejects external, protocol-relative, traversal, and malformed URLs before transport or reading credentials',
      () async {
        final config = _testConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'secret-access-token',
            refreshToken: 'secret-refresh-token',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );

        var httpCalls = 0;
        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: AuthTokenRefresher(
            storage: storage,
            executor: (_) async => throw StateError('Unused'),
          ),
          dioOverride: _buildStubDio(config, (_) async {
            httpCalls++;
            return _jsonResponse(200, <String, dynamic>{'success': true});
          }),
        );

        const rejectedInputs = <String>[
          'https://evil.com/warrants',
          'http://attacker.invalid/api/v1/warrants',
          'https://staging.invalid/api/v1/warrants',
          '//evil.com/warrants',
          r'\\evil.com\warrants',
          '/warrants/../secrets',
          '/warrants/../../etc/passwd',
          '/warrants#fragment',
          '/user@evil.com/warrants',
          '   ',
        ];

        for (final badPath in rejectedInputs) {
          await expectLater(
            () => client.request<void>(badPath, method: 'GET', parser: (_) {}),
            throwsA(isA<ValidationException>()),
            reason: 'Path "$badPath" must be rejected',
          );
        }

        expect(httpCalls, 0);
        expect(storage.readCalls, 0);
      },
    );

    test(
      'rejects baseUrl without approved /api/v1 prefix before reading credentials or transport',
      () async {
        final badConfig = _testConfig(baseUrl: 'https://staging.invalid/v2');
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc',
            refreshToken: 'ref',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );

        var httpCalls = 0;
        final client = ApiClient(
          config: badConfig,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: AuthTokenRefresher(
            storage: storage,
            executor: (_) async => throw StateError('Unused'),
          ),
          dioOverride: _buildStubDio(badConfig, (_) async {
            httpCalls++;
            return _jsonResponse(200, <String, dynamic>{});
          }),
        );

        await expectLater(
          () => client.request<void>('/warrants', method: 'GET', parser: (_) {}),
          throwsA(isA<ConfigurationException>()),
        );
        expect(httpCalls, 0);
        expect(storage.readCalls, 0);
      },
    );

    test(
      'preserves query parameters and resolves relative paths cleanly within /api/v1 origin',
      () async {
        final config = _testConfig();
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-ok',
            refreshToken: 'ref-ok',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );

        final observedUris = <Uri>[];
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
            observedUris.add(options.uri);
            expect(options.headers['Authorization'], 'Bearer acc-ok');
            return _jsonResponse(200, <String, dynamic>{'success': true});
          }),
        );

        await client.request<void>(
          '/warrants?page=2&search=tv',
          method: 'GET',
          parser: (_) {},
        );
        await client.request<void>(
          'customers',
          method: 'GET',
          queryParameters: <String, dynamic>{'search': 'a@b.com'},
          parser: (_) {},
        );

        expect(
          observedUris[0].toString(),
          'https://staging.invalid/api/v1/warrants?page=2&search=tv',
        );
        expect(observedUris[1].host, 'staging.invalid');
        expect(observedUris[1].path, '/api/v1/customers');
        expect(observedUris[1].queryParameters['search'], 'a@b.com');
      },
    );
  });

  group('S-02 — Guarantee Refresh Future Completion', () {
    test(
      '401 refresh with succeeding clearTokens clears storage and terminates with UnauthorizedException',
      () async {
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw const UnauthorizedException(
            code: 'refresh_revoked',
            message: 'Refresh revoked',
          ),
        )..markActiveSessionForTest(storage.tokens!);

        await expectLater(
          refresher.refreshSerialized(),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'refresh_revoked',
            ),
          ),
        );
        expect(storage.clearCalls, 1);
        expect(storage.tokens, isNull);
      },
    );

    test(
      '401 refresh when storage.clearTokens fails terminates promptly with StorageException and does not hang',
      () async {
        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
          throwOnClear: true,
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw const UnauthorizedException(
            code: 'refresh_revoked',
            message: 'Refresh revoked',
          ),
        )..markActiveSessionForTest(storage.tokens!);

        await expectLater(
          refresher.refreshSerialized().timeout(const Duration(seconds: 2)),
          throwsA(
            isA<StorageException>().having(
              (e) => e.code,
              'code',
              'session_cleanup_failed',
            ),
          ),
        );
        expect(storage.clearCalls, 1);
      },
    );

    test(
      'multiple concurrent callers all receive terminating failure when 401 refresh cleanup succeeds or fails',
      () async {
        // Case A: cleanup succeeds.
        final okStorage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );
        var execCallsA = 0;
        final refresherA = AuthTokenRefresher(
          storage: okStorage,
          executor: (_) async {
            execCallsA++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            throw const UnauthorizedException(code: 'refresh_expired');
          },
        )..markActiveSessionForTest(okStorage.tokens!);

        final resultsA = await Future.wait(
          List.generate(
            3,
            (_) => refresherA
                .refreshSerialized()
                .then<Object>((t) => t, onError: (Object e) => e),
          ),
        );
        expect(execCallsA, 1);
        expect(
          resultsA.every((r) => r is UnauthorizedException),
          isTrue,
        );
        expect(okStorage.tokens, isNull);

        // Case B: cleanup fails.
        final badStorage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-2',
            refreshToken: 'ref-2',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
          throwOnClear: true,
        );
        var execCallsB = 0;
        final refresherB = AuthTokenRefresher(
          storage: badStorage,
          executor: (_) async {
            execCallsB++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            throw const UnauthorizedException(code: 'refresh_revoked');
          },
        )..markActiveSessionForTest(badStorage.tokens!);

        final resultsB = await Future.wait(
          List.generate(
            3,
            (_) => refresherB
                .refreshSerialized()
                .then<Object>((t) => t, onError: (Object e) => e),
          ),
        ).timeout(const Duration(seconds: 2));

        expect(execCallsB, 1);
        expect(
          resultsB.every(
            (r) => r is StorageException && r.code == 'session_cleanup_failed',
          ),
          isTrue,
        );
      },
    );
  });

  group('S-03 — Strengthen New Session Generation & Overlapping Persistence', () {
    test(
      'new session established while an older refresh is in flight protects new credentials',
      () async {
        final refreshInFlight = Completer<void>();
        final releaseOldRefresh = Completer<TokenData>();

        final storage = _TrackingStorage(
          initialTokens: TokenData(
            accessToken: 'acc-user-1',
            refreshToken: 'ref-user-1',
            expiresAt: DateTime.utc(2026, 12, 12, 12),
          ),
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) {
            if (!refreshInFlight.isCompleted) {
              refreshInFlight.complete();
            }
            return releaseOldRefresh.future;
          },
        )..markActiveSessionForTest(storage.tokens!);

        final oldRefreshFuture = refresher.refreshSerialized();
        await refreshInFlight.future;

        final genBefore = refresher.sessionGeneration;
        final newSessionTokens = TokenData(
          accessToken: 'acc-user-2',
          refreshToken: 'ref-user-2',
          expiresAt: DateTime.utc(2026, 12, 12, 16),
        );
        await refresher.establishSessionTokens(newSessionTokens);
        expect(refresher.sessionGeneration, greaterThan(genBefore));

        releaseOldRefresh.complete(
          TokenData(
            accessToken: 'acc-user-1-rotated',
            refreshToken: 'ref-user-1-rotated',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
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

        expect(storage.tokens?.accessToken, 'acc-user-2');
        expect(storage.tokens?.refreshToken, 'ref-user-2');
      },
    );

    test(
      'old login persistence completing after a newer login does not overwrite or clear newer credentials',
      () async {
        final login1PersistEntered = Completer<void>();
        final releaseLogin1Persist = Completer<void>();

        final storage = _TrackingStorage(
          onReplace: (tokens) async {
            if (tokens.accessToken == 'acc-login-1') {
              login1PersistEntered.complete();
              await releaseLogin1Persist.future;
            }
          },
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );

        final login1Future = refresher.establishSessionTokens(
          TokenData(
            accessToken: 'acc-login-1',
            refreshToken: 'ref-login-1',
            expiresAt: DateTime.utc(2026, 12, 12, 14),
          ),
        );
        await login1PersistEntered.future;

        await refresher.establishSessionTokens(
          TokenData(
            accessToken: 'acc-login-2',
            refreshToken: 'ref-login-2',
            expiresAt: DateTime.utc(2026, 12, 12, 16),
          ),
        );
        expect(storage.tokens?.accessToken, 'acc-login-2');

        releaseLogin1Persist.complete();
        await expectLater(
          login1Future,
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.code,
              'code',
              'session_invalidated',
            ),
          ),
        );

        expect(storage.tokens?.accessToken, 'acc-login-2');
        expect(storage.tokens?.refreshToken, 'ref-login-2');
      },
    );

    test(
      'logout while login token persistence is delayed leaves zero credentials and unauthenticated state',
      () async {
        final loginPersistEntered = Completer<void>();
        final releaseLoginPersist = Completer<void>();

        final storage = _TrackingStorage(
          onReplace: (tokens) async {
            if (tokens.accessToken == 'acc-delayed-login') {
              loginPersistEntered.complete();
              await releaseLoginPersist.future;
            }
          },
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );

        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig()),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
          ],
        );
        addTearDown(container.dispose);

        final loginFuture = refresher.establishSessionTokens(
          TokenData(
            accessToken: 'acc-delayed-login',
            refreshToken: 'ref-delayed-login',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
          ),
        );
        await loginPersistEntered.future;

        await container.read(authControllerProvider.notifier).logout();
        expect(storage.tokens, isNull);

        releaseLoginPersist.complete();
        await expectLater(
          loginFuture,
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
      },
    );

    test(
      'multiple overlapping session transitions converge deterministically to the final winning session',
      () async {
        final login1Pause = Completer<void>();
        final releaseLogin1 = Completer<void>();
        final login2Pause = Completer<void>();
        final releaseLogin2 = Completer<void>();
        final logoutPause = Completer<void>();
        final releaseLogout = Completer<void>();

        var clearStep = 0;
        final storage = _TrackingStorage(
          onReplace: (tokens) async {
            if (tokens.accessToken == 'acc-1') {
              if (!login1Pause.isCompleted) login1Pause.complete();
              await releaseLogin1.future;
            } else if (tokens.accessToken == 'acc-2') {
              if (!login2Pause.isCompleted) login2Pause.complete();
              await releaseLogin2.future;
            }
          },
          onClear: () async {
            clearStep++;
            if (clearStep == 1) {
              if (!logoutPause.isCompleted) logoutPause.complete();
              await releaseLogout.future;
            }
          },
        );
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );
        final container = ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig()),
            secureStorageProvider.overrideWithValue(storage),
            authTokenRefresherProvider.overrideWithValue(refresher),
          ],
        );
        addTearDown(container.dispose);

        final f1 = refresher.establishSessionTokens(
          TokenData(
            accessToken: 'acc-1',
            refreshToken: 'ref-1',
            expiresAt: DateTime.utc(2026, 12, 12, 14),
          ),
        );
        await login1Pause.future;

        final f2 = refresher.establishSessionTokens(
          TokenData(
            accessToken: 'acc-2',
            refreshToken: 'ref-2',
            expiresAt: DateTime.utc(2026, 12, 12, 15),
          ),
        );
        await login2Pause.future;

        final fLogout = container.read(authControllerProvider.notifier).logout();
        await logoutPause.future;

        // Final winning login completes cleanly while older transitions are still paused.
        await refresher.establishSessionTokens(
          TokenData(
            accessToken: 'acc-final',
            refreshToken: 'ref-final',
            expiresAt: DateTime.utc(2026, 12, 12, 18),
          ),
        );
        expect(storage.tokens?.accessToken, 'acc-final');

        // Release older overlapping operations out of order.
        releaseLogout.complete();
        releaseLogin2.complete();
        releaseLogin1.complete();

        await Future.wait([
          fLogout,
          f1.catchError((Object _) {}),
          f2.catchError((Object _) {}),
        ]);

        expect(storage.tokens?.accessToken, 'acc-final');
        expect(storage.tokens?.refreshToken, 'ref-final');
      },
    );
  });

  group('S-04 — Session Restore Error Classification', () {
    final fixedNow = DateTime.utc(2026, 12, 12, 12);

    Future<AuthState> runRestoreWith({
      required _TrackingStorage storage,
      AuthContextFetcher? fetcher,
      Future<ResponseBody> Function(RequestOptions)? httpHandler,
    }) async {
      final config = _testConfig();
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
        dioOverride: _buildStubDio(
          config,
          httpHandler ?? (_) async => _jsonResponse(200, <String, dynamic>{}),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          clockProvider.overrideWithValue(() => fixedNow),
          secureStorageProvider.overrideWithValue(storage),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
          if (fetcher != null) authContextFetcherProvider.overrideWithValue(fetcher),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).initializeSession();
      return container.read(authControllerProvider);
    }

    TokenData validSeed() => TokenData(
          accessToken: 'acc-valid',
          refreshToken: 'ref-valid',
          expiresAt: fixedNow.add(const Duration(minutes: 10)),
        );

    test('HTTP 403 is classified as forbidden, preserves credentials, and is not network recoverable', () async {
      final storage = _TrackingStorage(initialTokens: validSeed());
      final state = await runRestoreWith(
        storage: storage,
        httpHandler: (_) async => _jsonResponse(403, <String, dynamic>{
          'success': false,
          'error': <String, dynamic>{
            'code': 'account_suspended',
            'message': 'Access restricted for this account.',
          },
          'meta': <String, dynamic>{
            'request_id': '0123456789abcdef0123456789abcdef',
          },
        }),
      );

      expect(state.status, AuthStatus.error);
      expect(state.failureKind, AuthFailureKind.forbidden);
      expect(state.canRetryRestore, isFalse);
      expect(storage.tokens?.refreshToken, 'ref-valid');
    });

    test('malformed JSON or schema incompatibility is classified as configuration error and preserves credentials', () async {
      final storageA = _TrackingStorage(initialTokens: validSeed());
      final stateA = await runRestoreWith(
        storage: storageA,
        httpHandler: (_) async => _jsonResponse(200, '<html>not json</html>'),
      );
      expect(stateA.status, AuthStatus.error);
      expect(stateA.failureKind, AuthFailureKind.configuration);
      expect(stateA.canRetryRestore, isFalse);
      expect(storageA.tokens?.refreshToken, 'ref-valid');

      final storageB = _TrackingStorage(initialTokens: validSeed());
      final stateB = await runRestoreWith(
        storage: storageB,
        fetcher: () => throw const FormatException('Missing Context envelope'),
      );
      expect(stateB.status, AuthStatus.error);
      expect(stateB.failureKind, AuthFailureKind.configuration);
      expect(stateB.canRetryRestore, isFalse);
      expect(storageB.tokens?.refreshToken, 'ref-valid');

      final storageC = _TrackingStorage(initialTokens: validSeed());
      final stateC = await runRestoreWith(
        storage: storageC,
        fetcher: () => throw const ServerException(
          code: 'invalid_response',
          message: 'Malformed refresh schema',
        ),
      );
      expect(stateC.status, AuthStatus.error);
      expect(stateC.failureKind, AuthFailureKind.configuration);
      expect(stateC.canRetryRestore, isFalse);
      expect(storageC.tokens?.refreshToken, 'ref-valid');
    });

    test('unexpected application error is classified as unexpected without network retry prompt and preserves credentials', () async {
      final storage = _TrackingStorage(initialTokens: validSeed());
      final state = await runRestoreWith(
        storage: storage,
        fetcher: () => throw StateError('Unexpected null dereference'),
      );

      expect(state.status, AuthStatus.error);
      expect(state.failureKind, AuthFailureKind.unexpected);
      expect(state.canRetryRestore, isFalse);
      expect(state.errorMessage, isNot(contains('network')));
      expect(storage.tokens?.refreshToken, 'ref-valid');
    });

    test('401 with failing clearTokens reports storage error rather than masking failure', () async {
      final storage = _TrackingStorage(
        initialTokens: validSeed(),
        throwOnClear: true,
      );
      final state = await runRestoreWith(
        storage: storage,
        fetcher: () => throw const UnauthorizedException(),
      );

      expect(state.status, AuthStatus.error);
      expect(state.failureKind, AuthFailureKind.storage);
      expect(state.canRetryRestore, isFalse);
    });

    test('storage read failure reports distinct AuthFailureKind.storage error', () async {
      final storage = _TrackingStorage(
        initialTokens: validSeed(),
        throwOnRead: true,
      );
      final state = await runRestoreWith(storage: storage);

      expect(state.status, AuthStatus.error);
      expect(state.failureKind, AuthFailureKind.storage);
      expect(state.canRetryRestore, isFalse);
    });
  });
}
