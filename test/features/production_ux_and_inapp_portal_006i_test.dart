import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/login_screen.dart';
import 'package:ewarrant_mobile/features/credits/data/credits_repository.dart';
import 'package:ewarrant_mobile/features/credits/domain/credit_models.dart';
import 'package:ewarrant_mobile/features/credits/domain/subscription_models.dart';
import 'package:ewarrant_mobile/features/credits/presentation/credits_providers.dart';
import 'package:ewarrant_mobile/features/customers/data/customer_repository.dart';
import 'package:ewarrant_mobile/features/customers/domain/customer_models.dart';
import 'package:ewarrant_mobile/features/customers/presentation/customers_controller.dart';
import 'package:ewarrant_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:ewarrant_mobile/features/dashboard/domain/dashboard_models.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/dashboard_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/owner_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/web_session/data/web_session_repository.dart';
import 'package:ewarrant_mobile/features/web_session/domain/web_session_models.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/in_app_portal_screen.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/web_session_providers.dart';
import 'package:ewarrant_mobile/shared/models/api_envelopes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class _InMemoryStorage implements SecureStorageService, DeviceIdentityStorage {
  TokenData? tokens;

  @override
  Future<TokenData?> readTokens() async => tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData next) async => tokens = next;

  @override
  Future<void> clearTokens() async => tokens = null;

  @override
  Future<String?> getOrCreateDeviceId() async => 'device-006i';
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
  ) =>
      handler(options);
}

ResponseBody _json(int status, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

class _SeededAuthController extends AuthController {
  _SeededAuthController(this._initialState);
  final AuthState _initialState;

  @override
  AuthState build() => _initialState;
}

class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository(this.data);
  final DashboardData data;

  @override
  Future<DashboardData> fetchDashboard({int? storeId}) async => data;
}

class _FakeCreditsRepository implements CreditsRepository {
  @override
  Future<CreditBalancesData> fetchBalances() async =>
      const CreditBalancesData(sms: 45, warrant: 12, whatsapp: 9);

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(active: true, endsAt: '2027-12-31');
}

class _FakeCustomerRepository implements CustomerRepository {
  @override
  Future<PaginatedListData<CustomerSummary>> listCustomers({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async =>
      const PaginatedListData<CustomerSummary>(
        items: <CustomerSummary>[],
        pagination:
            PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
      );
}

class _RecordingWebSessionRepository implements WebSessionRepository {
  final List<(String, String?)> requests = <(String, String?)>[];

  @override
  Future<WebSessionHandoffData> createWebSession({
    required String module,
    String? resource,
  }) async {
    requests.add((module, resource));
    return WebSessionHandoffData(
      validatedUri: Uri.parse(
        'https://ewarrant.co.tz/mobile-auth.php?code=single_use_006i_code',
      ),
      expiresInSeconds: 120,
    );
  }
}

AppConfig _prodConfig() => const AppConfig(
      environment: AppEnvironment.production,
      apiBaseUrl: 'https://ewarrant.co.tz/api/v1',
      appVariant: 'ewarrant',
      connectTimeout: Duration(seconds: 5),
      receiveTimeout: Duration(seconds: 5),
      sendTimeout: Duration(seconds: 5),
      enableDebugLogging: false,
      enableExternalBillingLinks: false,
    );

void main() {
  group('TASK 006I — Auth Context Hydration & active_store Fallback', () {
    test(
      'submitLoginAttempt calls GET /context immediately after login and hydrates real business.name, permissions, and active_store',
      () async {
        final config = _prodConfig();
        final storage = _InMemoryStorage();
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );

        final callOrder = <String>[];
        final dio = Dio(
          BaseOptions(
            baseUrl: config.apiBaseUrl,
            followRedirects: false,
            maxRedirects: 0,
          ),
        )..httpClientAdapter = _StubAdapter((options) async {
            callOrder.add('${options.method} ${options.path}');
            if (options.path == '/auth/login') {
              // Simulate real live POST /auth/login omitting business & permissions
              return _json(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'access_token': 'live-access-token',
                  'refresh_token': 'live-refresh-token',
                  'expires_at': '2026-12-25T12:00:00Z',
                  'user': <String, dynamic>{
                    'id': 21,
                    'name': 'William Owner',
                    'role': 'business_owner',
                  },
                },
                'meta': <String, dynamic>{'request_id': 'req-login-006i'},
              });
            }
            if (options.path == '/context') {
              expect(
                options.headers['Authorization'],
                'Bearer live-access-token',
              );
              return _json(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'user': <String, dynamic>{
                    'id': 21,
                    'name': 'William Owner',
                    'role': 'business_owner',
                  },
                  'business': <String, dynamic>{
                    'id': 88,
                    'name': 'Kariakoo Smart Electronics',
                  },
                  'permissions': <String>[
                    'create_warrant',
                    'view_warrants',
                    'manage_stock_products',
                    'view_financial_reports',
                  ],
                  'stores': <Map<String, dynamic>>[
                    <String, dynamic>{'id': 3, 'name': 'Kariakoo HQ'},
                    <String, dynamic>{'id': 4, 'name': 'Mlimani City'},
                  ],
                  'active_store': <String, dynamic>{
                    'id': 3,
                    'name': 'Kariakoo HQ',
                  },
                },
                'meta': <String, dynamic>{'request_id': 'req-ctx-006i'},
              });
            }
            return _json(404, <String, dynamic>{});
          });

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: dio,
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

        await container
            .read(authControllerProvider.notifier)
            .submitLoginAttempt(
              phone: '255712345678',
              password: 'password123',
            );

        expect(callOrder, <String>['POST /auth/login', 'GET /context']);
        final state = container.read(authControllerProvider);
        expect(state.isAuthenticated, isTrue);
        expect(state.role, FoundationUserRole.businessOwner);
        expect(state.context?.businessName, 'Kariakoo Smart Electronics');
        expect(state.context?.permissions, hasLength(4));
        expect(state.context?.stores, hasLength(2));
        expect(state.context?.activeStoreId, 3);
      },
    );

    test(
      'submitLoginAttempt falls back cleanly to login payload context when GET /context fails transiently',
      () async {
        final config = _prodConfig();
        final storage = _InMemoryStorage();
        final refresher = AuthTokenRefresher(
          storage: storage,
          executor: (_) async => throw StateError('Unused'),
        );
        final dio = Dio(BaseOptions(baseUrl: config.apiBaseUrl))
          ..httpClientAdapter = _StubAdapter((options) async {
            if (options.path == '/auth/login') {
              return _json(200, <String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'access_token': 'acc-fallback',
                  'refresh_token': 'ref-fallback',
                  'expires_at': '2026-12-25T12:00:00Z',
                  'user': <String, dynamic>{
                    'id': 21,
                    'name': 'Fallback Owner',
                    'role': 'owner',
                  },
                  'business': <String, dynamic>{
                    'id': 12,
                    'name': 'Fallback Shop',
                  },
                  'permissions': <String>['view_warrants'],
                },
                'meta': <String, dynamic>{'request_id': 'req-fb'},
              });
            }
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
            );
          });

        final client = ApiClient(
          config: config,
          storage: storage,
          logger: AppLogger(enabled: false),
          idGenerator: IdempotencyKeyGenerator(),
          tokenRefresher: refresher,
          dioOverride: dio,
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

        await container
            .read(authControllerProvider.notifier)
            .submitLoginAttempt(
              phone: '255712345678',
              password: 'password123',
            );

        final state = container.read(authControllerProvider);
        expect(state.isAuthenticated, isTrue);
        expect(state.context?.businessName, 'Fallback Shop');
        expect(state.context?.permissions, <String>['view_warrants']);
      },
    );

    test('UserContext.fromJson supports active_store as int or nested object when active_store_id is absent', () {
      final fromInt = UserContext.fromJson(<String, dynamic>{
        'active_store': 5,
      });
      expect(fromInt.activeStoreId, 5);

      final fromMap = UserContext.fromJson(<String, dynamic>{
        'active_store': <String, dynamic>{'id': 9, 'name': 'Dodoma Branch'},
      });
      expect(fromMap.activeStoreId, 9);

      expect(
        () => UserContext.fromJson(<String, dynamic>{'active_store': 0}),
        throwsFormatException,
      );
    });
  });

  group('TASK 006I — Clean Production Login, Home & Unified In-App Portal', () {
    testWidgets(
      'LoginScreen clears floating error popup immediately on input edit and removes developer copy',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(_prodConfig()),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.error('Invalid phone number or password.'),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const LoginScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invalid phone number or password.'), findsOneWidget);
        expect(find.text('Authentication Notice'), findsNothing);
        expect(find.text('Dismiss'), findsNothing);
        expect(find.textContaining('Production'), findsNothing);
        expect(find.textContaining('Role routing'), findsNothing);

        // Editing input immediately clears the floating popup
        await tester.enterText(find.byType(TextFormField).first, '0712');
        await tester.pumpAndSettle();
        expect(find.text('Invalid phone number or password.'), findsNothing);
      },
    );

    testWidgets(
      'OwnerDashboardShell renders real business name, Quick Actions, unified module rows without NATIVE/LOCKED badges, and opens web modules in InAppPortalScreen',
      (tester) async {
        final webRepo = _RecordingWebSessionRepository();
        Uri? renderedPortalUri;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(_prodConfig()),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.businessOwner,
                    isMockSession: false,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 1,
                        'name': 'Asha Mkwawa',
                        'role': 'business_owner',
                      },
                      business: <String, dynamic>{
                        'id': 10,
                        'name': 'Dar Digital Center',
                      },
                      permissions: <String>['create_warrant', 'view_warrants'],
                      stores: <StoreSummary>[
                        StoreSummary(id: 1, name: 'Posta Branch'),
                      ],
                      activeStoreId: 1,
                    ),
                  ),
                ),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  const DashboardData(
                    warrantCount: 42,
                    totalSales: 1850000,
                    stockValue: 6400000,
                    smsCredits: 90,
                    documentCredits: 12,
                    whatsappCredits: 9,
                    stockDashboardAccess: true,
                  ),
                ),
              ),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
              customerRepositoryProvider
                  .overrideWithValue(_FakeCustomerRepository()),
              webSessionRepositoryProvider.overrideWithValue(webRepo),
              inAppPortalSurfaceBuilderProvider.overrideWithValue(
                (context, uri) {
                  renderedPortalUri = uri;
                  return const Center(child: Text('Stubbed In-App WebView'));
                },
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Real business name + concise role + zero debug cards
        expect(find.text('Dar Digital Center'), findsWidgets);
        expect(find.text('Owner'), findsWidgets);
        expect(find.text('Available'), findsOneWidget);
        expect(find.text('Verify /me'), findsNothing);
        expect(find.text('Refresh /context'), findsNothing);
        expect(find.text('Account & Business Context'), findsNothing);
        expect(find.text('Backend Permissions'), findsNothing);

        // 1-tap Quick Action -> Customers
        await tester.tap(find.text('Customers'));
        await tester.pumpAndSettle();
        expect(find.text('Customers Directory'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Manage tab -> Category Cards -> drill into Administration -> unified rows without NATIVE / LOCKED / external-browser icons
        await tester.tap(find.text('Manage'));
        await tester.pumpAndSettle();
        expect(find.text('NATIVE'), findsNothing);
        expect(find.text('LOCKED'), findsNothing);
        expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);
        await tester.tap(find.text('Administration'));
        await tester.pumpAndSettle();

        // Tapping web-backed module ('Cashiers & Staff') stays INSIDE app via InAppPortalScreen
        await tester.tap(find.text('Cashiers & Staff'));
        await tester.pumpAndSettle();

        expect(webRepo.requests, contains(('cashiers', null)));
        expect(find.byType(InAppPortalScreen), findsOneWidget);
        expect(find.text('Stubbed In-App WebView'), findsOneWidget);
        expect(renderedPortalUri?.host, 'ewarrant.co.tz');
        expect(find.byTooltip('Refresh'), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(InAppPortalScreen), findsNothing);
      },
    );

    test(
      'InAppPortalScreen.evaluateNavigationUrl pins strictly to https://ewarrant.co.tz',
      () {
        expect(
          InAppPortalScreen.evaluateNavigationUrl(
            'https://ewarrant.co.tz/mobile-auth.php?code=abc123',
          ),
          NavigationDecision.navigate,
        );
        expect(
          InAppPortalScreen.evaluateNavigationUrl(
            'https://ewarrant.co.tz/view_warrant.php?uuid=9286e396-a04e-4801-9558-3f936e0ab5ff',
          ),
          NavigationDecision.navigate,
        );

        // Blocked schemes, downgrades, subdomains, external domains, ports, userInfo
        for (final blocked in <String?>[
          null,
          '',
          'http://ewarrant.co.tz/dashboard.php',
          'https://evil.com/phish',
          'https://ewarrant.co.tz.evil.com/mobile-auth.php',
          'https://sub.ewarrant.co.tz/dashboard.php',
          'https://ewarrant.co.tz:8443/dashboard.php',
          'https://admin@ewarrant.co.tz/dashboard.php',
          'javascript:alert(document.cookie)',
          'file:///data/data/tz.co.ewarrant.mobile/shared_prefs',
          'data:text/html,<script>alert(1)</script>',
        ]) {
          expect(
            InAppPortalScreen.evaluateNavigationUrl(blocked),
            NavigationDecision.prevent,
            reason: 'Must block navigation to: $blocked',
          );
        }
      },
    );
  });
}
