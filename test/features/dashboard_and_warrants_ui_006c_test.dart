import 'package:ewarrant_mobile/core/errors/app_exception.dart';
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
import 'package:ewarrant_mobile/shared/models/api_envelopes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
  _FakeCreditsRepository(this.onFetch);

  final Future<CreditBalancesData> Function() onFetch;

  @override
  Future<CreditBalancesData> fetchBalances() => onFetch();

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
  }) onList;

  @override
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) =>
      onList(page: page, perPage: perPage, search: search, storeId: storeId);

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

AuthState _ownerAuthState() {
  return const AuthState.authenticated(
    role: FoundationUserRole.businessOwner,
    isMockSession: true,
    context: UserContext(
      user: <String, dynamic>{
        'id': 1,
        'name': 'Asha Owner',
        'role': 'business_owner',
      },
      business: <String, dynamic>{'id': 10, 'name': 'Pwani Electronics'},
      stores: <StoreSummary>[
        StoreSummary(id: 1, name: 'Main Branch'),
        StoreSummary(id: 2, name: 'Kariakoo Branch'),
      ],
      activeStoreId: null,
      permissions: <String>['view_warrants', 'view_reports'],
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
        'name': 'Neema Cashier',
        'role': 'cashier',
      },
      business: <String, dynamic>{'id': 10, 'name': 'Pwani Electronics'},
      stores: <StoreSummary>[
        StoreSummary(id: 2, name: 'Kariakoo Branch'),
      ],
      activeStoreId: 2,
      permissions: <String>['view_warrants'],
    ),
  );
}

void main() {
  group('OwnerDashboardShell live Home & Warrants tab', () {
    testWidgets(
      'displays Quick Actions, live KPIs, credit balances, clean Stock status, and auto-dismissing Out-of-Credits popup',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository((_) async {
                  return const DashboardData(
                    warrantCount: 128,
                    totalSales: 4250000,
                    stockValue: 8900000,
                    smsCredits: 320,
                    documentCredits: 0,
                    whatsappCredits: 18,
                    trialActive: false,
                    stockSubscriptionActive: false,
                    stockDashboardAccess: false,
                    stockAccessModel: 'one_time_credit',
                  );
                }),
              ),
              creditsRepositoryProvider.overrideWithValue(
                _FakeCreditsRepository(() async {
                  return const CreditBalancesData(
                    sms: 320,
                    warrant: 0,
                    whatsapp: 18,
                  );
                }),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Out of Document Credits'), findsNothing);
        expect(find.text('Stock Dashboard Locked'), findsNothing);
        expect(
          find.text(
            'Warrant document credits are at 0. Top up credits before issuing new warranties.',
          ),
          findsOneWidget,
        );
        expect(find.text('Quick Actions'), findsOneWidget);
        expect(find.text('Issue Warrant'), findsOneWidget);
        expect(find.text('Quick Sale'), findsOneWidget);
        expect(find.text('Create Invoice'), findsOneWidget);
        expect(find.text('Customers'), findsOneWidget);
        expect(find.text('128'), findsOneWidget);
        expect(find.text('TZS 4,250,000'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('TZS 8,900,000'), 200);
        expect(find.text('TZS 8,900,000'), findsOneWidget);
        expect(find.text('Not activated'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('320'), 200);
        expect(find.text('320'), findsOneWidget);
        expect(find.text('18'), findsOneWidget);
      },
    );

    testWidgets(
      'Warrants tab supports populated list, pagination, search, empty, and error states',
      (tester) async {
        var failNext = false;
        final calls = <(int, String?)>[];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository((_) async {
                  return const DashboardData(
                    warrantCount: 2,
                    totalSales: 100000,
                    stockValue: 200000,
                    smsCredits: 10,
                    documentCredits: 5,
                    whatsappCredits: 3,
                    stockDashboardAccess: true,
                  );
                }),
              ),
              creditsRepositoryProvider.overrideWithValue(
                _FakeCreditsRepository(() async {
                  return const CreditBalancesData(sms: 10, warrant: 5, whatsapp: 3);
                }),
              ),
              warrantRepositoryProvider.overrideWithValue(
                _FakeWarrantRepository(({
                  required int page,
                  required int perPage,
                  String? search,
                  int? storeId,
                }) async {
                  calls.add((page, search));
                  if (failNext) {
                    throw const BackendUnreachableException();
                  }
                  if (search == 'empty') {
                    return const PaginatedListData<WarrantSummary>(
                      items: <WarrantSummary>[],
                      pagination: PaginationMeta(
                        page: 1,
                        perPage: 20,
                        total: 0,
                        totalPages: 0,
                      ),
                    );
                  }
                  if (page == 1) {
                    return PaginatedListData<WarrantSummary>(
                      items: <WarrantSummary>[
                        WarrantSummary.fromJson(<String, dynamic>{
                          'id': 101,
                          'hash_code': 'aa11bb22',
                          'customer_name': 'Juma Bakari',
                          'phone': '255712111222',
                          'product_name': 'Tecno Camon 30',
                          'serial_number': 'SN-101',
                          'price': 550000,
                          'status': 'active',
                        }),
                      ],
                      pagination: const PaginationMeta(
                        page: 1,
                        perPage: 20,
                        total: 2,
                        totalPages: 2,
                      ),
                    );
                  }
                  return PaginatedListData<WarrantSummary>(
                    items: <WarrantSummary>[
                      WarrantSummary.fromJson(<String, dynamic>{
                        'id': 102,
                        'hash_code': 'cc33dd44',
                        'customer_name': 'Mariam Said',
                        'product_name': 'Infinix Note 40',
                        'status': 'expired',
                      }),
                    ],
                    pagination: const PaginationMeta(
                      page: 2,
                      perPage: 20,
                      total: 2,
                      totalPages: 2,
                    ),
                  );
                }),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Switch to Warrants tab
        await tester.tap(find.text('Warrants').last);
        await tester.pumpAndSettle();

        expect(find.text('Juma Bakari'), findsOneWidget);
        expect(find.text('Tecno Camon 30'), findsOneWidget);
        expect(find.text('Load more warrants'), findsOneWidget);

        // Load page 2
        await tester.tap(find.text('Load more warrants'));
        await tester.pumpAndSettle();
        expect(find.text('Mariam Said'), findsOneWidget);
        expect(calls, contains((2, '')));

        // Search returning empty state
        await tester.enterText(find.byType(TextField), 'empty');
        await tester.tap(find.byTooltip('Search warrants'));
        await tester.pumpAndSettle();
        expect(find.text('No Matching Warrants'), findsOneWidget);

        // Error state
        failNext = true;
        await tester.enterText(find.byType(TextField), 'trigger-error');
        await tester.tap(find.byTooltip('Search warrants'));
        await tester.pumpAndSettle();
        expect(find.text('Unable to Load Warrants'), findsOneWidget);
      },
    );
  });

  group('CashierDashboardShell RBAC, redaction & 403 non-logout', () {
    testWidgets(
      'redacts stock_value and total_sales on Cashier Home and strips buying_price/purchase_price on Warrants tab',
      (tester) async {
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_cashierAuthState()),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository((storeId) async {
                  expect(storeId, 2);
                  return const DashboardData(
                    warrantCount: 19,
                    totalSales: 7654321,
                    stockValue: 9876543,
                    smsCredits: 100,
                    documentCredits: 10,
                    whatsappCredits: 5,
                    stockDashboardAccess: true,
                  );
                }),
              ),
              warrantRepositoryProvider.overrideWithValue(
                _FakeWarrantRepository(({
                  required int page,
                  required int perPage,
                  String? search,
                  int? storeId,
                }) async {
                  expect(storeId, 2);
                  return PaginatedListData<WarrantSummary>(
                    items: <WarrantSummary>[
                      WarrantSummary.fromJson(<String, dynamic>{
                        'id': 501,
                        'hash_code': 'cash501a',
                        'customer_name': 'Hassan Mussa',
                        'product_name': 'Redmi Note 13',
                        'price': 420000,
                        'buying_price': 311111,
                        'purchase_price': 322222,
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

        // Store-scoped warrants visible; owner financial totals hidden
        expect(find.text('19'), findsOneWidget);
        expect(find.text('Stock Value'), findsNothing);
        expect(find.text('Total Sales'), findsNothing);
        expect(find.textContaining('7,654,321'), findsNothing);
        expect(find.textContaining('9,876,543'), findsNothing);

        // Switch to Warrants tab
        await tester.tap(find.text('Warrants').last);
        await tester.pumpAndSettle();

        expect(find.text('Hassan Mussa'), findsOneWidget);
        expect(find.textContaining('311111'), findsNothing);
        expect(find.textContaining('322222'), findsNothing);

        // Verify in-memory Cashier state stripped buying_price & purchase_price
        final warrantsState = container.read(warrantsDirectoryProvider);
        expect(warrantsState.items, hasLength(1));
        expect(warrantsState.items.first.extra.containsKey('buying_price'), isFalse);
        expect(warrantsState.items.first.extra.containsKey('purchase_price'), isFalse);
      },
    );

    testWidgets(
      'handles 403 Forbidden on Cashier Dashboard and Warrants cleanly without logging user out',
      (tester) async {
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_cashierAuthState()),
              ),
              dashboardRepositoryProvider.overrideWithValue(
                _FakeDashboardRepository((_) async {
                  throw const ForbiddenException(
                    message: 'Dashboard access denied for this cashier role.',
                  );
                }),
              ),
              warrantRepositoryProvider.overrideWithValue(
                _FakeWarrantRepository(({
                  required int page,
                  required int perPage,
                  String? search,
                  int? storeId,
                }) async {
                  throw const ForbiddenException(
                    message: 'Permission View Warrants is disabled.',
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

        // 403 on Dashboard does NOT log out
        expect(find.text('Branch Metrics Restricted'), findsOneWidget);
        expect(
          find.text('Dashboard access denied for this cashier role.'),
          findsOneWidget,
        );
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);

        // Switch to Warrants tab -> 403 does NOT log out
        await tester.tap(find.text('Warrants').last);
        await tester.pumpAndSettle();

        expect(find.text('Warrants Access Restricted'), findsOneWidget);
        expect(
          find.text('Permission View Warrants is disabled.'),
          findsOneWidget,
        );
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      },
    );
  });
}
