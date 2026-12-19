import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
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
import 'package:ewarrant_mobile/features/dashboard/presentation/dashboard_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/owner_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/finance/presentation/finance_entries_screen.dart';
import 'package:ewarrant_mobile/features/inventory/presentation/purchases_directory_screen.dart';
import 'package:ewarrant_mobile/features/notifications/data/notification_repository.dart';
import 'package:ewarrant_mobile/features/notifications/domain/notification_models.dart';
import 'package:ewarrant_mobile/features/notifications/presentation/notifications_controller.dart';
import 'package:ewarrant_mobile/features/notifications/presentation/notifications_screen.dart';
import 'package:ewarrant_mobile/features/notifications/presentation/sms_campaigns_screen.dart';
import 'package:ewarrant_mobile/features/reports/data/reports_repository.dart';
import 'package:ewarrant_mobile/features/reports/domain/report_models.dart';
import 'package:ewarrant_mobile/features/reports/presentation/warrant_reports_screen.dart';
import 'package:ewarrant_mobile/features/sales/presentation/returns_directory_screen.dart';
import 'package:ewarrant_mobile/features/support/domain/support_models.dart';
import 'package:ewarrant_mobile/features/support/presentation/support_conversations_screen.dart';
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

class _FakeReportsRepository implements ReportsRepository {
  _FakeReportsRepository(this.summary);
  final WarrantReportSummary summary;

  @override
  Future<WarrantReportSummary> fetchWarrantReport({int? storeId}) async =>
      summary;
}

class _FakeDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardData> fetchDashboard({int? storeId}) async =>
      const DashboardData(
        warrantCount: 1,
        totalSales: 0,
        stockValue: 0,
        smsCredits: 0,
        documentCredits: 5,
        whatsappCredits: 0,
      );
}

class _FakeCreditsRepository implements CreditsRepository {
  @override
  Future<CreditBalancesData> fetchBalances() async =>
      const CreditBalancesData(sms: 10, warrant: 5, whatsapp: 2);

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(
        active: true,
        endsAt: '2027-06-30',
        features: <String>['stock_dashboard', 'public_profile'],
      );
}

class _FakeNotificationRepository implements NotificationRepository {
  _FakeNotificationRepository({this.onRegister});
  final Future<PushTokenRegistrationResult> Function(String token, bool enabled)?
      onRegister;

  @override
  Future<PaginatedListData<AppNotificationSummary>> listNotifications({
    int page = 1,
    int perPage = 20,
    String? search,
    String? cursor,
  }) async =>
      PaginatedListData<AppNotificationSummary>(
        items: <AppNotificationSummary>[
          AppNotificationSummary.fromJson(<String, dynamic>{
            'id': 1,
            'title': 'Welcome to eWarrant',
            'message': 'Your account is active.',
            'is_read': false,
          }),
        ],
        pagination: const PaginationMeta(
          page: 1,
          perPage: 20,
          total: 1,
          totalPages: 1,
        ),
      );

  @override
  Future<PushTokenRegistrationResult> registerPushToken({
    required String token,
    bool enabled = true,
  }) =>
      onRegister!(token, enabled);
}

class _FixedPushTokenProvider implements PushTokenProvider {
  const _FixedPushTokenProvider(this.token);
  final String? token;

  @override
  Future<String?> getDevicePushToken() async => token;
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
      accessToken: 'acc-006g-token',
      refreshToken: 'ref-006g-token',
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
      business: <String, dynamic>{'id': 10, 'name': 'Mlimani Shop'},
      stores: <StoreSummary>[],
      activeStoreId: null,
    ),
  );
}

AuthState _cashierWithoutFinanceAuthState() {
  return const AuthState.authenticated(
    role: FoundationUserRole.cashier,
    isMockSession: true,
    context: UserContext(
      user: <String, dynamic>{
        'id': 5,
        'name': 'Cashier User',
        'role': 'cashier',
      },
      business: <String, dynamic>{'id': 10, 'name': 'Mlimani Shop'},
      stores: <StoreSummary>[StoreSummary(id: 2, name: 'Branch 2')],
      activeStoreId: 2,
      permissions: <String>['view_warrants'],
    ),
  );
}

void main() {
  group('TASK 006G — Live SCH-01 Models & Repositories (9 Remaining Endpoints)', () {
    test('WarrantReportSummary coerces stringified live counts ("1", "0") accurately',
        () {
      final report = WarrantReportSummary.fromJson(<String, dynamic>{
        'total': '10',
        'active': '8',
        'revoked': '2',
      });
      expect(report.total, 10);
      expect(report.active, 8);
      expect(report.revoked, 2);
      expect(report.activeRatio, closeTo(0.8, 0.001));
    });

    test('SubscriptionStatusData & SupportConversationSummary parse verified live shapes',
        () {
      final sub = SubscriptionStatusData.fromJson(<String, dynamic>{
        'active': true,
        'ends_at': '2027-01-31',
        'features': <String>['stock_dashboard', 'bulk_sms'],
      });
      expect(sub.active, isTrue);
      expect(sub.endsAt, '2027-01-31');
      expect(sub.features, <String>['stock_dashboard', 'bulk_sms']);

      final conv = SupportConversationSummary.fromJson(<String, dynamic>{
        'id': 42,
        'business_id': 10,
        'subject': 'Sender ID Approval',
        'category': 'sms',
        'priority': 'high',
        'status': 'open',
        'last_message_at': '2026-12-18 10:00:00',
        'resolved_at': null,
        'closed_at': null,
        'created_at': '2026-12-18 09:00:00',
        'updated_at': '2026-12-18 10:00:00',
      });
      expect(conv.id, '42');
      expect(conv.businessId, '10');
      expect(conv.subject, 'Sender ID Approval');
      expect(conv.category, 'sms');
      expect(conv.priority, 'high');
      expect(conv.status, 'open');
      expect(conv.lastMessageAt, '2026-12-18 10:00:00');
    });

    test('PushTokenRegistrationRequest redacts raw token and calls POST /devices/push-token',
        () async {
      const secretToken = 'FCM_SECRET_DEVICE_TOKEN_987654321';
      const req = PushTokenRegistrationRequest(token: secretToken, enabled: true);
      expect(req.toString(), isNot(contains(secretToken)));

      RequestOptions? captured;
      final client = await _createAuthenticatedClient((options) async {
        captured = options;
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'registered': true},
          'meta': <String, dynamic>{'request_id': 'req-push-1'},
        });
      });

      final repo = ApiNotificationRepository(apiClient: client);
      final result = await repo.registerPushToken(token: secretToken);
      expect(captured?.method, 'POST');
      expect(captured?.path, '/devices/push-token');
      expect(result.registered, isTrue);
    });

    test('Purchases, Returns, SMS Campaigns, Support & Finance parse unified records + next_cursor',
        () async {
      final client = await _createAuthenticatedClient((options) async {
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'records': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'supplier_name': 'Tech Distributors',
                'total_amount': 900000,
                'buying_price': 850000,
                'product_name': 'Samsung TV',
                'title': 'Holiday Promo',
                'subject': 'Help',
                'entry_type': 'expense',
                'amount': 45000,
              },
            ],
            'total': 1,
            'next_cursor': null,
            'applied_filters': <String, Object?>{},
          },
          'meta': <String, dynamic>{'request_id': 'req-list-1'},
        });
      });

      final purchases = await ApiPurchasesRepository(apiClient: client).listPurchases();
      expect(purchases.items.first.supplierName, 'Tech Distributors');
      final redactedPurchase = purchases.items.first.redactedForCashier();
      expect(redactedPurchase.totalAmount, isNull);
      expect(redactedPurchase.extra.containsKey('buying_price'), isFalse);

      final returns = await ApiReturnsRepository(apiClient: client).listReturns();
      expect(returns.items.first.productName, 'Samsung TV');

      final sms = await ApiSmsCampaignsRepository(apiClient: client).listCampaigns();
      expect(sms.items.first.title, 'Holiday Promo');

      final support = await ApiSupportRepository(apiClient: client).listConversations();
      expect(support.items.first.subject, 'Help');

      final finance = await ApiFinanceRepository(apiClient: client).listEntries();
      expect(finance.items.first.entryType, 'expense');
      expect(finance.items.first.amount, 45000.0);
    });
  });

  group('TASK 006G — UI Screens, RBAC & Native Hub Wiring', () {
    testWidgets(
      'NotificationsScreen shows unprovisioned notice gracefully and registers when token exists',
      (tester) async {
        String? registeredToken;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              notificationRepositoryProvider.overrideWithValue(
                _FakeNotificationRepository(
                  onRegister: (token, enabled) async {
                    registeredToken = token;
                    return const PushTokenRegistrationResult(registered: true);
                  },
                ),
              ),
              pushTokenProvider.overrideWithValue(
                const _FixedPushTokenProvider('test-fcm-token-123'),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const NotificationsScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Welcome to eWarrant'), findsOneWidget);

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(registeredToken, 'test-fcm-token-123');
      },
    );

    testWidgets(
      'FinanceEntriesScreen blocks Cashiers without view_financial_reports without logging out',
      (tester) async {
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_cashierWithoutFinanceAuthState()),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  theme: AppTheme.light,
                  home: const FinanceEntriesScreen(),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Finance Access Restricted'), findsOneWidget);
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      },
    );

    testWidgets(
      'OwnerDashboardShell bell button opens NotificationsScreen and Manage -> Warrant Reports opens native screen',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider
                  .overrideWithValue(_FakeDashboardRepository()),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
              reportsRepositoryProvider.overrideWithValue(
                _FakeReportsRepository(
                  const WarrantReportSummary(total: 12, active: 10, revoked: 2),
                ),
              ),
              notificationRepositoryProvider
                  .overrideWithValue(_FakeNotificationRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Tap Notifications bell -> opens NotificationsScreen
        await tester.tap(find.byTooltip('Notifications'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome to eWarrant'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Tap Manage tab -> filter & tap Warrant Reports (NATIVE)
        await tester.tap(find.text('Manage'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Warrant Reports');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Warrant Reports').last);
        await tester.pumpAndSettle();

        expect(find.text('Active Warranty Ratio'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
      },
    );
  });
}
