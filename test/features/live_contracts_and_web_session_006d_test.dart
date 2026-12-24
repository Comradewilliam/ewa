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
import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:ewarrant_mobile/features/credits/data/credits_repository.dart';
import 'package:ewarrant_mobile/features/credits/domain/credit_models.dart';
import 'package:ewarrant_mobile/features/credits/domain/subscription_models.dart';
import 'package:ewarrant_mobile/features/credits/presentation/credits_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:ewarrant_mobile/features/dashboard/domain/dashboard_models.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/cashier_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/dashboard_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/owner_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/warrants/data/warrant_repository.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_form_models.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_models.dart';
import 'package:ewarrant_mobile/features/warrants/presentation/warrants_controller.dart';
import 'package:ewarrant_mobile/features/web_session/data/web_session_launcher.dart';
import 'package:ewarrant_mobile/features/web_session/data/web_session_repository.dart';
import 'package:ewarrant_mobile/features/web_session/domain/web_session_models.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/in_app_portal_screen.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/web_session_providers.dart';
import 'package:ewarrant_mobile/shared/models/api_envelopes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryStorage implements SecureStorageService {
  TokenData? _tokens;

  @override
  Future<void> clearTokens() async => _tokens = null;

  @override
  Future<TokenData?> readTokens() async => _tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData tokens) async =>
      _tokens = tokens;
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
  _FakeCreditsRepository(this.data);
  final CreditBalancesData data;

  @override
  Future<CreditBalancesData> fetchBalances() async => data;

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(active: false);
}

class _FakeWarrantRepository implements WarrantRepository {
  _FakeWarrantRepository(this.onList);

  final Future<PaginatedListData<WarrantSummary>> Function({
    required int page,
    required int perPage,
    String? search,
    int? storeId,
    String? cursor,
  }) onList;

  @override
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) =>
      onList(
        page: page,
        perPage: perPage,
        search: search,
        storeId: storeId,
        cursor: cursor,
      );

  @override
  Future<WarrantFormOptions> fetchFormOptions({int? storeId}) =>
      throw UnimplementedError();

  @override
  Future<List<CustomerSuggestion>> suggestCustomers({
    required String search,
    int? storeId,
  }) async =>
      const <CustomerSuggestion>[];

  @override
  Future<List<ProductSuggestion>> suggestProducts({
    required String search,
    bool stockOnly = false,
    int? storeId,
  }) async =>
      const <ProductSuggestion>[];

  @override
  Future<CreatedWarrantResult> createWarrant(
    CreateWarrantRequest request, {
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();
}

class _FakeWebSessionRepository implements WebSessionRepository {
  _FakeWebSessionRepository(this.onCreate);

  final Future<WebSessionHandoffData> Function({
    required String module,
    String? resource,
  }) onCreate;

  @override
  Future<WebSessionHandoffData> createWebSession({
    required String module,
    String? resource,
  }) =>
      onCreate(module: module, resource: resource);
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

Future<ApiClient> _createAuthenticatedClient(
  Future<ResponseBody> Function(RequestOptions options) handler,
) async {
  const config = AppConfig(
    environment: AppEnvironment.production,
    apiBaseUrl: 'https://ewarrant.co.tz/api/v1',
    appVariant: 'ewarrant',
    connectTimeout: Duration(seconds: 5),
    receiveTimeout: Duration(seconds: 5),
    sendTimeout: Duration(seconds: 5),
    enableDebugLogging: false,
  );
  final storage = _InMemoryStorage();
  final tokens = TokenData(
    accessToken: 'acc-006d-token',
    refreshToken: 'ref-006d-token',
    expiresAt: DateTime.utc(2027, 1, 1),
  );
  final refresher = AuthTokenRefresher(
    storage: storage,
    executor: (_) async => throw StateError('Unexpected refresh'),
  );
  await refresher.establishSessionTokens(tokens);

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
  )..httpClientAdapter = _StubAdapter(handler);

  return ApiClient(
    config: config,
    storage: storage,
    logger: AppLogger(enabled: false),
    idGenerator: IdempotencyKeyGenerator(),
    tokenRefresher: refresher,
    dioOverride: dio,
  );
}

AuthState _ownerAuthState() {
  return const AuthState.authenticated(
    role: FoundationUserRole.businessOwner,
    isMockSession: true,
    context: UserContext(
      user: <String, dynamic>{
        'id': 1,
        'name': 'Owner User',
        'role': 'business_owner',
      },
      business: <String, dynamic>{'id': 10, 'name': 'Mlimani Electronics'},
      stores: <StoreSummary>[],
      activeStoreId: null,
      permissions: <String>['view_warrants'],
    ),
  );
}

AuthState _cashierAuthState() {
  return const AuthState.authenticated(
    role: FoundationUserRole.cashier,
    isMockSession: true,
    context: UserContext(
      user: <String, dynamic>{
        'id': 5,
        'name': 'Cashier User',
        'role': 'cashier',
      },
      business: <String, dynamic>{'id': 10, 'name': 'Mlimani Electronics'},
      stores: <StoreSummary>[StoreSummary(id: 2, name: 'Kariakoo Branch')],
      activeStoreId: 2,
      permissions: <String>['view_warrants'],
    ),
  );
}

void main() {
  group('Part 1 — TASK 006C-R1 Live Contract & Hardening', () {
    test('PaginatedListData parses live records + total + next_cursor + applied_filters',
        () {
      final parsed = PaginatedListData.fromJson<WarrantSummary>(
        <String, dynamic>{
          'records': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 10046,
              'uuid': '9286e396-a04e-4801-9558-3f936e0ab5ff',
              'number': '8354c55a',
              'customer_name': 'Sample Customer',
              'customer_phone': '0700000001',
              'product_name': 'Sample Product',
              'status': 'active',
              'expires_at': '2026-11-18',
              'created_at': '2026-11-11 12:03:09',
            },
          ],
          'total': 25,
          'next_cursor': 'cursor_page_2',
          'applied_filters': <String, Object?>{'search': null},
        },
        WarrantSummary.fromJson,
      );

      expect(parsed.items, hasLength(1));
      expect(parsed.items.first.warrantHashCode, '8354c55a');
      expect(parsed.items.first.displayReference, '8354c55a');
      expect(parsed.items.first.phone, '0700000001');
      expect(parsed.items.first.extra.containsKey('number'), isFalse);
      expect(parsed.nextCursor, 'cursor_page_2');
      expect(parsed.hasMore, isTrue);
      expect(parsed.pagination.total, 25);
      expect(parsed.appliedFilters['search'], isNull);
    });

    test('ApiWarrantRepository omits store_id when null and sends cursor on next page',
        () async {
      final capturedQueries = <Map<String, dynamic>>[];
      final client = await _createAuthenticatedClient((options) async {
        capturedQueries.add(Map<String, dynamic>.from(options.queryParameters));
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'records': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 10046,
                'uuid': '9286e396-a04e-4801-9558-3f936e0ab5ff',
                'number': '8354c55a',
                'customer_name': 'Sample Customer',
                'status': 'active',
              },
            ],
            'total': 2,
            'next_cursor': 'cur_abc',
            'applied_filters': <String, Object?>{'search': null},
          },
          'meta': <String, dynamic>{'request_id': 'req-live-1'},
        });
      });

      final repo = ApiWarrantRepository(apiClient: client);
      final first = await repo.listWarrants(storeId: null);
      expect(capturedQueries.first.containsKey('store_id'), isFalse);
      expect(first.nextCursor, 'cur_abc');

      await repo.listWarrants(cursor: first.nextCursor, storeId: null);
      expect(capturedQueries.last['cursor'], 'cur_abc');
      expect(capturedQueries.last.containsKey('store_id'), isFalse);
    });

    test('WarrantSummary.redactedForCashier recursively strips nested buying/purchase cost keys',
        () {
      final item = WarrantSummary.fromJson(<String, dynamic>{
        'id': 99,
        'number': 'aa11bb22',
        'buying_price': 100000,
        'product': <String, dynamic>{
          'name': 'Laptop X',
          'buying_price': 850000,
          'purchase_price': 840000,
          'brand': 'Acme',
        },
        'rows': <Map<String, dynamic>>[
          <String, dynamic>{
            'sku': 'SKU-1',
            'cost_price': 400000,
            'profit': 120000,
          },
        ],
      });

      final redacted = item.redactedForCashier();
      expect(redacted.extra.containsKey('buying_price'), isFalse);

      final nestedProduct = redacted.extra['product']! as Map<String, Object?>;
      expect(nestedProduct['brand'], 'Acme');
      expect(nestedProduct.containsKey('buying_price'), isFalse);
      expect(nestedProduct.containsKey('purchase_price'), isFalse);

      final nestedRows = redacted.extra['rows']! as List<Object?>;
      final firstRow = nestedRows.first! as Map<String, Object?>;
      expect(firstRow['sku'], 'SKU-1');
      expect(firstRow.containsKey('cost_price'), isFalse);
      expect(firstRow.containsKey('profit'), isFalse);
    });

    test('DashboardData parses omitted/null total_sales & stock_value safely while rejecting malformed strings',
        () {
      final cashierResilient = DashboardData.fromJson(<String, dynamic>{
        'warrant_count': 4,
        'total_sales': null,
        'sms_credits': 10,
        'document_credits': 2,
        'whatsapp_credits': 0,
      });
      expect(cashierResilient.totalSales, 0.0);
      expect(cashierResilient.stockValue, 0.0);

      expect(
        () => DashboardData.fromJson(<String, dynamic>{
          'warrant_count': 4,
          'total_sales': 'not-a-number',
          'sms_credits': 10,
          'document_credits': 2,
          'whatsapp_credits': 0,
        }),
        throwsFormatException,
      );
    });
  });

  group('Part 2 — TASK 006D WebSessionHandoffService & Security Invariants', () {
    test('WebSessionCatalog contains all 40 official OpenAPI module keys', () {
      expect(WebSessionCatalog.officialModuleKeys, hasLength(40));
      expect(WebSessionCatalog.allModules, hasLength(40));
      expect(WebSessionCatalog.findByKey('credits')?.isBillingSensitive, isTrue);
      expect(
        WebSessionCatalog.findByKey('subscriptions')?.isBillingSensitive,
        isTrue,
      );
      expect(
        WebSessionCatalog.findByKey('view-warrant')?.requiresResourceUuid,
        isTrue,
      );
    });

    test('WebSessionUrlValidator pins strictly to https://ewarrant.co.tz/mobile-auth.php?code=... without leaking token',
        () {
      const secretCode = 'SUPER_SECRET_ONE_TIME_CODE_999';
      final valid = WebSessionUrlValidator.validateAndParse(
        'https://ewarrant.co.tz/mobile-auth.php?code=$secretCode',
      );
      expect(valid.scheme, 'https');
      expect(valid.host, 'ewarrant.co.tz');
      expect(valid.path, '/mobile-auth.php');

      final handoff = WebSessionHandoffData(
        validatedUri: valid,
        expiresInSeconds: 120,
      );
      expect(handoff.toString(), isNot(contains(secretCode)));

      final rejectedUrls = <String>[
        'http://ewarrant.co.tz/mobile-auth.php?code=$secretCode',
        'https://evil.ewarrant.co.tz/mobile-auth.php?code=$secretCode',
        'https://ewarrant.co.tz.evil.com/mobile-auth.php?code=$secretCode',
        'https://ewarrant.co.tz:8443/mobile-auth.php?code=$secretCode',
        'https://user:pass@ewarrant.co.tz/mobile-auth.php?code=$secretCode',
        'https://ewarrant.co.tz/mobile-auth.php?code=$secretCode#frag',
        'https://ewarrant.co.tz/other.php?code=$secretCode',
        'https://ewarrant.co.tz/mobile-auth.php',
        'javascript:alert(1)',
        'file:///etc/passwd?code=$secretCode',
      ];

      for (final badUrl in rejectedUrls) {
        try {
          WebSessionUrlValidator.validateAndParse(badUrl);
          fail('Expected ValidationException for $badUrl');
        } on ValidationException catch (error) {
          expect(error.message, isNot(contains(secretCode)));
          expect(error.message, isNot(contains(badUrl)));
        }
      }
    });

    test('ApiWebSessionRepository validates module/UUID and calls POST /auth/web-session without retry/idempotency',
        () async {
      RequestOptions? captured;
      final client = await _createAuthenticatedClient((options) async {
        captured = options;
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'url': 'https://ewarrant.co.tz/mobile-auth.php?code=token_abc_123',
            'expires_in': 120,
          },
          'meta': <String, dynamic>{'request_id': 'req-ws-1'},
        });
      });

      final repo = ApiWebSessionRepository(apiClient: client);

      await expectLater(
        repo.createWebSession(module: 'unknown-module'),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        repo.createWebSession(module: 'view-warrant', resource: 'not-a-uuid'),
        throwsA(isA<ValidationException>()),
      );

      final result = await repo.createWebSession(
        module: 'view-warrant',
        resource: '9286e396-a04e-4801-9558-3f936e0ab5ff',
      );
      expect(captured?.method, 'POST');
      expect(captured?.path, '/auth/web-session');
      expect(captured?.data, <String, Object?>{
        'module': 'view-warrant',
        'resource': '9286e396-a04e-4801-9558-3f936e0ab5ff',
      });
      expect(captured?.headers.containsKey('Idempotency-Key'), isFalse);
      expect(captured?.headers.containsKey('X-App-Variant'), isFalse);
      expect(result.expiresInSeconds, 120);
      expect(result.validatedUri.path, '/mobile-auth.php');
    });

    test('WebSessionHandoffService launches validated URI and hides token on launch failure',
        () async {
      const secretCode = 'DO_NOT_LEAK_TOKEN_XYZ';
      Uri? launchedUri;
      final repo = _FakeWebSessionRepository(({
        required String module,
        String? resource,
      }) async {
        return WebSessionHandoffData(
          validatedUri: Uri.parse(
            'https://ewarrant.co.tz/mobile-auth.php?code=$secretCode',
          ),
          expiresInSeconds: 120,
        );
      });

      final okService = WebSessionHandoffService(
        repository: repo,
        urlLauncher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );
      await okService.openModule(module: 'customers');
      expect(launchedUri?.host, 'ewarrant.co.tz');

      final failingService = WebSessionHandoffService(
        repository: repo,
        urlLauncher: (_) async => false,
      );
      try {
        await failingService.openModule(module: 'customers');
        fail('Expected ServerException when launcher returns false');
      } on ServerException catch (error) {
        expect(error.message, isNot(contains(secretCode)));
      }
    });
  });

  group('Part 2 — Owner 40-Module Hub, Billing Guard & Warrant Handoff UI', () {
    testWidgets(
      'Owner tabs 2–4 render searchable modules, badge locked stock, guard billing modules, and launch warrant view-warrant',
      (tester) async {
        final launchedCalls = <(String, String?)>[];
        final fakeRepo = _FakeWebSessionRepository(({
          required String module,
          String? resource,
        }) async {
          launchedCalls.add((module, resource));
          return WebSessionHandoffData(
            validatedUri: Uri.parse(
              'https://ewarrant.co.tz/mobile-auth.php?code=test_code',
            ),
            expiresInSeconds: 120,
          );
        });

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
                  enableExternalBillingLinks: true,
                ),
              ),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  const DashboardData(
                    warrantCount: 1,
                    totalSales: 100000,
                    stockValue: 0,
                    smsCredits: 5,
                    documentCredits: 5,
                    whatsappCredits: 0,
                    stockDashboardAccess: false,
                  ),
                ),
              ),
              creditsRepositoryProvider.overrideWithValue(
                _FakeCreditsRepository(
                  const CreditBalancesData(sms: 5, warrant: 5, whatsapp: 0),
                ),
              ),
              warrantRepositoryProvider.overrideWithValue(
                _FakeWarrantRepository(({
                  required int page,
                  required int perPage,
                  String? search,
                  int? storeId,
                  String? cursor,
                }) async {
                  return PaginatedListData<WarrantSummary>(
                    items: <WarrantSummary>[
                      WarrantSummary.fromJson(<String, dynamic>{
                        'id': 10046,
                        'uuid': '9286e396-a04e-4801-9558-3f936e0ab5ff',
                        'number': '8354c55a',
                        'customer_name': 'Owner Customer',
                        'product_name': 'Samsung TV',
                        'status': 'active',
                      }),
                    ],
                    pagination: const PaginationMeta(
                      page: 1,
                      perPage: 20,
                      total: 1,
                      totalPages: 1,
                    ),
                  );
                }),
              ),
              webSessionRepositoryProvider.overrideWithValue(fakeRepo),
              webSessionUrlLauncherProvider.overrideWithValue((_) async => true),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Tab 1: Warrants -> tap View / Export Certificate -> opens InAppPortalScreen
        await tester.tap(find.text('Warrants').last);
        await tester.pumpAndSettle();
        expect(find.text('Ref: 8354c55a'), findsOneWidget);
        expect(find.text('View / Export Certificate'), findsOneWidget);

        await tester.tap(find.text('View / Export Certificate'));
        await tester.pumpAndSettle();
        expect(
          launchedCalls,
          contains(('view-warrant', '9286e396-a04e-4801-9558-3f936e0ab5ff')),
        );
        expect(find.byType(InAppPortalScreen), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        // Tab 2: Operations -> Category Cards (zero LOCKED/NATIVE badges) -> drill into Inventory & Stock -> Stock Dashboard
        await tester.tap(find.text('Operations'));
        await tester.pumpAndSettle();
        expect(find.text('Inventory & Stock'), findsOneWidget);
        expect(find.text('LOCKED'), findsNothing);
        expect(find.text('NATIVE'), findsNothing);

        await tester.tap(find.text('Inventory & Stock'));
        await tester.pumpAndSettle();
        expect(find.text('Stock Dashboard'), findsOneWidget);

        await tester.tap(find.text('Stock Dashboard'));
        await tester.pumpAndSettle();
        expect(launchedCalls, contains(('stock-dashboard', null)));
        expect(find.byType(InAppPortalScreen), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        // Tab 3: Messaging (direct list)
        await tester.tap(find.text('Messaging'));
        await tester.pumpAndSettle();
        expect(find.text('Bulk SMS'), findsOneWidget);
        expect(find.text('WhatsApp Channel'), findsOneWidget);

        // Tab 4: Manage -> drill into Billing & Plan -> billing-sensitive confirmation guard on Credits
        await tester.tap(find.text('Manage'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Billing & Plan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Credits & History'));
        await tester.pumpAndSettle();

        expect(find.text('Open External Web Portal'), findsOneWidget);
        expect(launchedCalls.where((c) => c.$1 == 'credits'), isEmpty);

        // Cancel does not launch
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(launchedCalls.where((c) => c.$1 == 'credits'), isEmpty);

        // Confirm launches credits
        await tester.tap(find.text('Credits & History'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue to Web Portal'));
        await tester.pumpAndSettle();
        expect(launchedCalls, contains(('credits', null)));
      },
    );

    testWidgets(
      'CashierDashboardShell never exposes Owner web-portal handoff links on Warrants tab',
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
                  enableExternalBillingLinks: true,
                ),
              ),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_cashierAuthState()),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  const DashboardData(
                    warrantCount: 1,
                    totalSales: 0,
                    stockValue: 0,
                    smsCredits: 0,
                    documentCredits: 5,
                    whatsappCredits: 0,
                  ),
                ),
              ),
              warrantRepositoryProvider.overrideWithValue(
                _FakeWarrantRepository(({
                  required int page,
                  required int perPage,
                  String? search,
                  int? storeId,
                  String? cursor,
                }) async {
                  return PaginatedListData<WarrantSummary>(
                    items: <WarrantSummary>[
                      WarrantSummary.fromJson(<String, dynamic>{
                        'id': 10046,
                        'uuid': '9286e396-a04e-4801-9558-3f936e0ab5ff',
                        'number': '8354c55a',
                        'customer_name': 'Branch Customer',
                        'product_name': 'Phone A',
                        'status': 'active',
                      }),
                    ],
                    pagination: const PaginationMeta(
                      page: 1,
                      perPage: 20,
                      total: 1,
                      totalPages: 1,
                    ),
                  );
                }),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CashierDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Warrants').last);
        await tester.pumpAndSettle();

        expect(find.text('Branch Customer'), findsOneWidget);
        expect(find.text('View / Export Certificate'), findsNothing);
        expect(find.text('View / Export in Web Portal'), findsNothing);
      },
    );
  });
}
