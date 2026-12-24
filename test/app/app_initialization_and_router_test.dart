import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/app/app.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/connectivity_monitor.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/core/theme/app_colors.dart';
import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/core/theme/app_typography.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/splash_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeStorage implements SecureStorageService, DeviceIdentityStorage {
  TokenData? _tokens;

  @override
  Future<void> clearTokens() async => _tokens = null;

  @override
  Future<TokenData?> readTokens() async => _tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData tokens) async =>
      _tokens = tokens;

  @override
  Future<String?> getOrCreateDeviceId() async => 'test-device-uuid';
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

void main() {
  group('Theme Configuration', () {
    test('uses Material 3, official brand colors, and Barlow typography', () {
      final theme = AppTheme.light;
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, AppColors.primaryNavy);
      expect(theme.colorScheme.secondary, AppColors.secondaryGold);
      expect(theme.textTheme.bodyLarge?.fontFamily, AppTypography.fontFamily);
      expect(theme.textTheme.headlineMedium?.fontFamily, AppTypography.fontFamily);
    });
  });

  group('Application Initialization & Router Behavior', () {
    Widget buildTestApp({
      required Future<ResponseBody> Function(RequestOptions options) apiHandler,
      Future<void> Function(String accessToken)? remoteLogoutHandler,
    }) {
      const config = AppConfig(
        environment: AppEnvironment.production,
        apiBaseUrl: 'https://ewarrant.co.tz/api/v1',
        appVariant: 'ewarrant',
        connectTimeout: Duration(seconds: 5),
        receiveTimeout: Duration(seconds: 5),
        sendTimeout: Duration(seconds: 5),
        enableDebugLogging: false,
      );
      final storage = _FakeStorage();
      final dio = Dio(
        BaseOptions(
          baseUrl: config.apiBaseUrl,
          followRedirects: false,
          maxRedirects: 0,
          headers: const <String, Object?>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      )..httpClientAdapter = _StubAdapter(apiHandler);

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
        dioOverride: dio,
      );

      return ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          connectivityMonitorProvider.overrideWithValue(
            ConnectivityMonitor(adapter: _FakeConnectivityAdapter()),
          ),
          authTokenRefresherProvider.overrideWithValue(refresher),
          apiClientProvider.overrideWithValue(client),
          authRemoteLogoutExecutorProvider.overrideWithValue(
            remoteLogoutHandler ?? (_) async {},
          ),
        ],
        child: const EwarrantApp(),
      );
    }

    testWidgets('boots from Splash into production Login screen without mock preview buttons',
        (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          apiHandler: (_) async => _jsonResponse(200, <String, dynamic>{}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign in to your account'), findsOneWidget);
      expect(find.text('Electronic Warrants Management System'), findsOneWidget);
      expect(find.textContaining('Production'), findsNothing);
      expect(find.textContaining('Role routing, store scope'), findsNothing);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Preview Business Owner Shell'), findsNothing);
      expect(find.text('Preview Cashier Shell'), findsNothing);
    });

    testWidgets('shows auto-dismissing floating error popup on invalid login credentials (401)',
        (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          apiHandler: (options) async {
            expect(options.path, '/auth/login');
            return _jsonResponse(401, <String, dynamic>{
              'success': false,
              'error': <String, dynamic>{
                'code': 'invalid_credentials',
                'message': 'Invalid phone number or password.',
              },
              'meta': <String, dynamic>{
                'request_id': '0123456789abcdef0123456789abcdef',
              },
            });
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '255712345678');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');

      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Authentication Notice'), findsNothing);
      expect(find.text('Dismiss'), findsNothing);
      expect(find.text('Invalid phone number or password.'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3600));
      await tester.pumpAndSettle();
      expect(find.text('Invalid phone number or password.'), findsNothing);
    });

    testWidgets('logs in as Owner, hydrates /context, renders clean Home without debug cards, and logs out cleanly',
        (tester) async {
      var remoteLogoutCalled = false;
      var contextCalled = false;
      await tester.pumpWidget(
        buildTestApp(
          apiHandler: (options) async {
            if (options.path == '/auth/login') {
              return _jsonResponse(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'access_token': 'acc-owner',
                  'refresh_token': 'ref-owner',
                  'expires_at': '2026-12-13T12:00:00Z',
                  'user': <String, dynamic>{
                    'id': 1,
                    'name': 'Owner Test',
                    'role': 'business_owner',
                  },
                },
                'meta': <String, dynamic>{
                  'request_id': '0123456789abcdef0123456789abcdef',
                },
              });
            }
            if (options.path == '/context') {
              contextCalled = true;
              return _jsonResponse(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'user': <String, dynamic>{
                    'id': 1,
                    'name': 'Owner Test',
                    'role': 'business_owner',
                  },
                  'business': <String, dynamic>{
                    'id': 10,
                    'name': 'Mlimani Tech Ltd',
                  },
                  'permissions': <String>['manage_cashiers', 'view_reports'],
                  'stores': <Map<String, dynamic>>[
                    <String, dynamic>{'id': 1, 'name': 'Main Branch'},
                    <String, dynamic>{'id': 2, 'name': 'Kariakoo Branch'},
                  ],
                  'active_store_id': null,
                },
                'meta': <String, dynamic>{
                  'request_id': '0123456789abcdef0123456789abcdef',
                },
              });
            }
            return _jsonResponse(404, <String, dynamic>{});
          },
          remoteLogoutHandler: (token) async {
            expect(token, 'acc-owner');
            remoteLogoutCalled = true;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '255712345678');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(contextCalled, isTrue);
      expect(find.text('Mlimani Tech Ltd'), findsWidgets);
      expect(find.text('Owner'), findsWidgets);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Verify /me'), findsNothing);
      expect(find.text('Refresh /context'), findsNothing);
      expect(
        find.textContaining('Authenticated via Official eWarrant API'),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(remoteLogoutCalled, isTrue);
      expect(find.text('Sign in to your account'), findsOneWidget);
    });

    testWidgets('logs in as Cashier, displays real business & branch scope without debug cards, and logs out cleanly',
        (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          apiHandler: (options) async {
            if (options.path == '/auth/login' || options.path == '/context') {
              return _jsonResponse(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'access_token': 'acc-cashier',
                  'refresh_token': 'ref-cashier',
                  'expires_at': '2026-12-13T12:00:00Z',
                  'user': <String, dynamic>{
                    'id': 5,
                    'name': 'Cashier Test',
                    'role': 'cashier',
                  },
                  'business': <String, dynamic>{
                    'id': 10,
                    'name': 'Mlimani Tech Ltd',
                  },
                  'permissions': <String>['create_warrant'],
                  'stores': <Map<String, dynamic>>[
                    <String, dynamic>{'id': 2, 'name': 'Kariakoo Branch'},
                  ],
                  'active_store_id': 2,
                },
                'meta': <String, dynamic>{
                  'request_id': '0123456789abcdef0123456789abcdef',
                },
              });
            }
            return _jsonResponse(404, <String, dynamic>{});
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '0712345678');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Mlimani Tech Ltd'), findsWidgets);
      expect(find.text('Cashier • Kariakoo Branch'), findsOneWidget);
      expect(find.text('create_warrant'), findsNothing);
      expect(find.text('Verify /me'), findsNothing);

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to your account'), findsOneWidget);
    });

    testWidgets('SplashScreen renders official branding assets and user-friendly copy without technical jargon',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(
              const AppConfig(
                environment: AppEnvironment.production,
                apiBaseUrl: 'https://ewarrant.co.tz/api/v1',
                appVariant: 'ewarrant',
                connectTimeout: Duration(seconds: 5),
                receiveTimeout: Duration(seconds: 5),
                sendTimeout: Duration(seconds: 5),
                enableDebugLogging: false,
              ),
            ),
            secureStorageProvider.overrideWithValue(_FakeStorage()),
            connectivityMonitorProvider.overrideWithValue(
              ConnectivityMonitor(adapter: _FakeConnectivityAdapter()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SplashScreen(),
          ),
        ),
      );

      expect(find.bySemanticsLabel('eWarrant brand emblem'), findsOneWidget);
      expect(find.bySemanticsLabel('eWarrant'), findsOneWidget);
      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(indicator.color, AppColors.secondaryGold);
      expect(
        find.text('Electronic Warrants Management System'),
        findsOneWidget,
      );
      expect(find.text('Getting your account ready...'), findsOneWidget);
      expect(
        find.text('Please wait while we prepare your workspace.'),
        findsOneWidget,
      );
      expect(find.textContaining('Checking session'), findsNothing);
      expect(find.textContaining('Production'), findsNothing);
    });
  });
}
