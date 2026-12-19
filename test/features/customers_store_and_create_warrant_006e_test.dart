import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/endpoint_policy.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/features/authentication/data/auth_repository.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:ewarrant_mobile/features/credits/data/credits_repository.dart';
import 'package:ewarrant_mobile/features/credits/domain/credit_models.dart';
import 'package:ewarrant_mobile/features/credits/domain/subscription_models.dart';
import 'package:ewarrant_mobile/features/credits/presentation/credits_providers.dart';
import 'package:ewarrant_mobile/features/customers/data/customer_repository.dart';
import 'package:ewarrant_mobile/features/customers/domain/customer_models.dart';
import 'package:ewarrant_mobile/features/customers/presentation/customers_controller.dart';
import 'package:ewarrant_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:ewarrant_mobile/features/dashboard/domain/dashboard_models.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/cashier_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/dashboard_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/owner_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/warrants/data/warrant_repository.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_form_models.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_models.dart';
import 'package:ewarrant_mobile/features/warrants/presentation/create_warrant_screen.dart';
import 'package:ewarrant_mobile/features/warrants/presentation/warrants_controller.dart';
import 'package:ewarrant_mobile/shared/models/api_envelopes.dart';
import 'package:ewarrant_mobile/shared/widgets/widgets.dart';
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
  _FakeDashboardRepository(this.onFetch);
  final Future<DashboardData> Function(int? storeId) onFetch;

  @override
  Future<DashboardData> fetchDashboard({int? storeId}) => onFetch(storeId);
}

class _FakeCreditsRepository implements CreditsRepository {
  @override
  Future<CreditBalancesData> fetchBalances() async =>
      const CreditBalancesData(sms: 10, warrant: 5, whatsapp: 2);

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(active: false);
}

class _FakeCustomerRepository implements CustomerRepository {
  _FakeCustomerRepository(this.onList);

  final Future<PaginatedListData<CustomerSummary>> Function({
    required int page,
    required int perPage,
    String? search,
    int? storeId,
    String? cursor,
  }) onList;

  @override
  Future<PaginatedListData<CustomerSummary>> listCustomers({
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
}

class _FakeWarrantRepository implements WarrantRepository {
  _FakeWarrantRepository({this.onCreate});

  final Future<CreatedWarrantResult> Function(
    CreateWarrantRequest request,
    String idempotencyKey,
  )? onCreate;

  @override
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async {
    return const PaginatedListData<WarrantSummary>(
      items: <WarrantSummary>[],
      pagination: PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
    );
  }

  @override
  Future<WarrantFormOptions> fetchFormOptions({int? storeId}) async {
    return const WarrantFormOptions(
      warrantyPeriods: <WarrantyPeriodOption>[
        WarrantyPeriodOption(label: '6 Months', days: 180),
        WarrantyPeriodOption(label: '1 Year', days: 365),
      ],
      defaultWarrantyDays: 365,
      termsHtml:
          '<p>Standard warranty &amp; support.</p><ul><li>Keep receipt</li></ul><script>alert(1)</script>',
      recordAsSaleDefault: true,
      notificationMode: 'sms',
      whatsappEnabled: true,
      smsCredits: 20,
      warrantCredits: 0,
    );
  }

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
  }) {
    return onCreate!(request, idempotencyKey);
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    required this.onUpdateStore,
    required this.onFetchContext,
  });

  final Future<UserContext> Function(int? storeId, bool allStores) onUpdateStore;
  final Future<UserContext> Function() onFetchContext;

  @override
  Future<UserContext> fetchContext() => onFetchContext();

  @override
  Future<UserContext> fetchMe() => onFetchContext();

  @override
  Future<AuthData> login(LoginRequest request) => throw UnimplementedError();

  @override
  Future<void> logoutRemote(String accessToken) async {}

  @override
  Future<UserContext> updateActiveStore({
    int? storeId,
    bool allStores = false,
  }) =>
      onUpdateStore(storeId, allStores);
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
  final refresher = AuthTokenRefresher(
    storage: storage,
    executor: (_) async => throw StateError('Unexpected refresh'),
  );
  await refresher.establishSessionTokens(
    TokenData(
      accessToken: 'acc-006e-token',
      refreshToken: 'ref-006e-token',
      expiresAt: DateTime.utc(2027, 1, 1),
    ),
  );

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

void main() {
  group('Envelope & Model Contracts (TASK 006E)', () {
    test('PaginatedListData parses numeric and string next_cursor safely', () {
      final numericCursor = PaginatedListData.fromJson<CustomerSummary>(
        <String, dynamic>{
          'records': <Map<String, dynamic>>[
            <String, dynamic>{'id': 1, 'name': 'Amina', 'phone': '0712000111'},
          ],
          'total': 50,
          'next_cursor': 10045,
        },
        CustomerSummary.fromJson,
      );
      expect(numericCursor.nextCursor, '10045');
      expect(numericCursor.hasMore, isTrue);

      final emptyCursor = PaginatedListData.fromJson<CustomerSummary>(
        <String, dynamic>{
          'records': const <Map<String, dynamic>>[],
          'total': 0,
          'next_cursor': '   ',
        },
        CustomerSummary.fromJson,
      );
      expect(emptyCursor.nextCursor, isNull);
    });

    test('WarrantFormOptions parses live fields and sanitizes terms_html cleanly',
        () {
      final options = WarrantFormOptions.fromJson(<String, dynamic>{
        'warranty_periods': <Map<String, dynamic>>[
          <String, dynamic>{'label': '3 Months', 'days': 90},
          <String, dynamic>{'label': '1 Year', 'days': 365},
        ],
        'default_warranty_days': 365,
        'terms_html':
            '<h3>Terms &amp; Conditions</h3><p>Valid with receipt.</p><ul><li>No water damage</li></ul><script>evil()</script>',
        'record_as_sale_default': true,
        'notification_mode': 'whatsapp',
        'whatsapp_enabled': true,
        'sms_credits': 15,
        'warrant_credits': 0,
      });

      expect(options.warrantyPeriods, hasLength(2));
      expect(options.defaultWarrantyDays, 365);
      expect(options.isOutOfWarrantCredits, isTrue);
      expect(options.plainTermsText, contains('Terms & Conditions'));
      expect(options.plainTermsText, contains('• No water damage'));
      expect(options.plainTermsText, isNot(contains('<script>')));
      expect(options.plainTermsText, isNot(contains('evil()')));
      expect(options.plainTermsText, isNot(contains('<p>')));
    });

    test('ApiWarrantRepository.createWarrant sends UUID Idempotency-Key and omits store_id when null',
        () async {
      RequestOptions? captured;
      final client = await _createAuthenticatedClient((options) async {
        captured = options;
        return _jsonResponse(201, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'id': 10999,
            'uuid': '9286e396-a04e-4801-9558-3f936e0ab5ff',
            'number': 'beef1234',
            'status': 'active',
          },
          'meta': <String, dynamic>{'request_id': 'req-create-1'},
        });
      });

      final repo = ApiWarrantRepository(apiClient: client);
      final key = IdempotencyKeyGenerator().generateUuidV4();
      final result = await repo.createWarrant(
        const CreateWarrantRequest(
          customerName: 'Amina Juma',
          phone: '0712345678',
          warrantyDays: 365,
          storeId: null,
          rows: <WarrantItemDraft>[
            WarrantItemDraft(productName: 'Samsung A55', unitPrice: 650000),
          ],
        ),
        idempotencyKey: key,
      );

      expect(captured?.method, 'POST');
      expect(captured?.path, '/warrants');
      expect(captured?.headers['Idempotency-Key'], key);
      expect(EndpointPolicy.isValidUuid(captured?.headers['Idempotency-Key']?.toString()), isTrue);
      final sentBody = captured?.data as Map<String, Object?>;
      expect(sentBody.containsKey('store_id'), isFalse);
      expect(result.number, 'beef1234');
      expect(result.uuid, '9286e396-a04e-4801-9558-3f936e0ab5ff');
    });
  });

  group('Customers Directory & Cashier 403 Non-Logout', () {
    testWidgets(
      'Cashier Tab 3 renders native CustomersDirectoryView and handles 403 without logout',
      (tester) async {
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.cashier,
                    isMockSession: true,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 5,
                        'name': 'Neema Cashier',
                        'role': 'cashier',
                      },
                      business: <String, dynamic>{'id': 10, 'name': 'Shop'},
                      stores: <StoreSummary>[
                        StoreSummary(id: 2, name: 'Kariakoo Branch'),
                      ],
                      activeStoreId: 2,
                      permissions: <String>['view_warrants'],
                    ),
                  ),
                ),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  (_) async => const DashboardData(
                    warrantCount: 3,
                    totalSales: 0,
                    stockValue: 0,
                    smsCredits: 0,
                    documentCredits: 5,
                    whatsappCredits: 0,
                  ),
                ),
              ),
              customerRepositoryProvider.overrideWithValue(
                _FakeCustomerRepository(({
                  required int page,
                  required int perPage,
                  String? search,
                  int? storeId,
                  String? cursor,
                }) async {
                  throw const ForbiddenException(
                    message: 'Customers directory is restricted for this cashier.',
                  );
                }),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  theme: AppTheme.light,
                  home: const CashierDashboardShell(),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Single-store Cashier must NOT see store switcher
        expect(find.byTooltip('Switch active store'), findsNothing);

        // Tap Customers tab -> 403 handled cleanly without logout
        await tester.tap(find.text('Customers'));
        await tester.pumpAndSettle();

        expect(find.text('Customers Access Restricted'), findsOneWidget);
        expect(
          find.text('Customers directory is restricted for this cashier.'),
          findsOneWidget,
        );
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      },
    );
  });

  group('Multi-Store Context Switcher & Single-Location Guard', () {
    testWidgets(
      'hides Store Switcher for single-location Owners and switches + refreshes context for multi-store Owners',
      (tester) async {
        // 1. Single-location Owner (stores: []) -> hidden
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('single-owner-scope'),
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.businessOwner,
                    isMockSession: true,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 1,
                        'name': 'Single Owner',
                        'role': 'business_owner',
                      },
                      business: <String, dynamic>{'id': 10, 'name': 'Solo Shop'},
                      stores: <StoreSummary>[],
                      activeStoreId: null,
                    ),
                  ),
                ),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  (_) async => const DashboardData(
                    warrantCount: 1,
                    totalSales: 0,
                    stockValue: 0,
                    smsCredits: 0,
                    documentCredits: 5,
                    whatsappCredits: 0,
                  ),
                ),
              ),
              creditsRepositoryProvider.overrideWithValue(_FakeCreditsRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Switch active store'), findsNothing);

        // 2. Multi-store Owner (2 stores) -> visible & switches via PUT /context/store + GET /context
        final dashboardStoreIds = <int?>[];
        int? switchedTo;
        final fakeAuthRepo = _FakeAuthRepository(
          onUpdateStore: (storeId, allStores) async {
            switchedTo = allStores ? null : storeId;
            return UserContext(
              user: const <String, dynamic>{
                'id': 1,
                'name': 'Multi Owner',
                'role': 'business_owner',
              },
              business: const <String, dynamic>{'id': 10, 'name': 'Multi Shop'},
              stores: const <StoreSummary>[
                StoreSummary(id: 1, name: 'Main Branch'),
                StoreSummary(id: 2, name: 'City Branch'),
              ],
              activeStoreId: switchedTo,
            );
          },
          onFetchContext: () async {
            return UserContext(
              user: const <String, dynamic>{
                'id': 1,
                'name': 'Multi Owner',
                'role': 'business_owner',
              },
              business: const <String, dynamic>{'id': 10, 'name': 'Multi Shop'},
              stores: const <StoreSummary>[
                StoreSummary(id: 1, name: 'Main Branch'),
                StoreSummary(id: 2, name: 'City Branch'),
              ],
              activeStoreId: switchedTo,
            );
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('multi-owner-scope'),
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuthRepo),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.businessOwner,
                    isMockSession: true,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 1,
                        'name': 'Multi Owner',
                        'role': 'business_owner',
                      },
                      business: <String, dynamic>{'id': 10, 'name': 'Multi Shop'},
                      stores: <StoreSummary>[
                        StoreSummary(id: 1, name: 'Main Branch'),
                        StoreSummary(id: 2, name: 'City Branch'),
                      ],
                      activeStoreId: null,
                    ),
                  ),
                ),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository((storeId) async {
                  dashboardStoreIds.add(storeId);
                  return DashboardData(
                    warrantCount: storeId == 2 ? 77 : 10,
                    totalSales: 0,
                    stockValue: 0,
                    smsCredits: 0,
                    documentCredits: 5,
                    whatsappCredits: 0,
                  );
                }),
              ),
              creditsRepositoryProvider.overrideWithValue(_FakeCreditsRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Switch active store'), findsOneWidget);
        await tester.tap(find.byTooltip('Switch active store'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('City Branch'));
        await tester.pumpAndSettle();

        expect(switchedTo, 2);
        expect(dashboardStoreIds, contains(2));
        expect(find.text('77'), findsOneWidget);
      },
    );
  });

  group('CreateWarrantScreen Idempotency, 422 Mapping & Cashier RBAC', () {
    testWidgets(
      'preserves Idempotency-Key across retry, maps 422 field errors, and regenerates key after edit',
      (tester) async {
        final capturedKeys = <String>[];
        var attempt = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.businessOwner,
                    isMockSession: true,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 1,
                        'name': 'Owner',
                        'role': 'business_owner',
                      },
                      business: <String, dynamic>{'id': 10, 'name': 'Shop'},
                      stores: <StoreSummary>[],
                      activeStoreId: null,
                    ),
                  ),
                ),
              ),
              warrantRepositoryProvider.overrideWithValue(
                _FakeWarrantRepository(
                  onCreate: (request, key) async {
                    capturedKeys.add(key);
                    attempt++;
                    if (attempt == 1) {
                      throw const NetworkTimeoutException();
                    }
                    if (attempt == 2) {
                      throw const ValidationException(
                        message: 'Validation failed.',
                        fields: <String, List<String>>{
                          'phone': <String>['Phone number is already flagged.'],
                        },
                      );
                    }
                    return const CreatedWarrantResult(
                      id: '10500',
                      uuid: '9286e396-a04e-4801-9558-3f936e0ab5ff',
                      number: 'abcd5678',
                    );
                  },
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CreateWarrantScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Non-blocking 0-credit warning banner shown
        expect(find.text('Out of Warrant Credits'), findsOneWidget);

        // Fill form
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Customer Name *'),
          'Amina Juma',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number *'),
          '0712345678',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Product Name *'),
          'Samsung Galaxy A55',
        );

        // Attempt 1 -> NetworkTimeoutException
        final mainScrollable = find.byType(Scrollable).first;
        final submitButton = find.byType(EwPrimaryButton);
        await tester.scrollUntilVisible(
          submitButton,
          200,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(submitButton);
        await tester.pumpAndSettle();
        await tester.tap(submitButton);
        await tester.pumpAndSettle();
        expect(capturedKeys, hasLength(1));

        // Attempt 2 (retry without editing) -> MUST reuse exact same Idempotency-Key!
        await tester.scrollUntilVisible(
          submitButton,
          200,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(submitButton);
        await tester.pumpAndSettle();
        await tester.tap(submitButton);
        await tester.pumpAndSettle();
        expect(capturedKeys, hasLength(2));
        expect(capturedKeys[1], capturedKeys[0]);

        // 422 inline field error displayed under phone field
        await tester.scrollUntilVisible(
          find.text('Phone number is already flagged.'),
          -200,
          scrollable: mainScrollable,
        );
        expect(find.text('Phone number is already flagged.'), findsOneWidget);

        // Edit phone -> Idempotency-Key MUST regenerate on Attempt 3!
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number *'),
          '0712345679',
        );
        await tester.scrollUntilVisible(
          submitButton,
          200,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(submitButton);
        await tester.pumpAndSettle();
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(capturedKeys, hasLength(3));
        expect(capturedKeys[2], isNot(capturedKeys[0]));
        expect(find.text('Warrant Issued'), findsOneWidget);
        expect(find.text('View / Export in Web Portal'), findsOneWidget);
      },
    );

    testWidgets(
      'gates + Issue Warrant FAB on Cashier Warrants tab strictly by create_warrant permission',
      (tester) async {
        // Without create_warrant -> hidden
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('cashier-no-create'),
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.cashier,
                    isMockSession: true,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 5,
                        'name': 'Cashier NoCreate',
                        'role': 'cashier',
                      },
                      business: <String, dynamic>{'id': 10, 'name': 'Shop'},
                      stores: <StoreSummary>[
                        StoreSummary(id: 2, name: 'Branch'),
                      ],
                      activeStoreId: 2,
                      permissions: <String>['view_warrants'],
                    ),
                  ),
                ),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  (_) async => const DashboardData(
                    warrantCount: 0,
                    totalSales: 0,
                    stockValue: 0,
                    smsCredits: 0,
                    documentCredits: 5,
                    whatsappCredits: 0,
                  ),
                ),
              ),
              warrantRepositoryProvider.overrideWithValue(_FakeWarrantRepository()),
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
        expect(find.text('Issue Warrant'), findsNothing);

        // With create_warrant -> visible
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('cashier-with-create'),
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(
                  const AuthState.authenticated(
                    role: FoundationUserRole.cashier,
                    isMockSession: true,
                    context: UserContext(
                      user: <String, dynamic>{
                        'id': 5,
                        'name': 'Cashier WithCreate',
                        'role': 'cashier',
                      },
                      business: <String, dynamic>{'id': 10, 'name': 'Shop'},
                      stores: <StoreSummary>[
                        StoreSummary(id: 2, name: 'Branch'),
                      ],
                      activeStoreId: 2,
                      permissions: <String>['view_warrants', 'create_warrant'],
                    ),
                  ),
                ),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository(
                  (_) async => const DashboardData(
                    warrantCount: 0,
                    totalSales: 0,
                    stockValue: 0,
                    smsCredits: 0,
                    documentCredits: 5,
                    whatsappCredits: 0,
                  ),
                ),
              ),
              warrantRepositoryProvider.overrideWithValue(_FakeWarrantRepository()),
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
        expect(find.text('Issue Warrant'), findsOneWidget);
      },
    );
  });
}
