import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_state.dart';
import 'package:ewarrant_mobile/features/authentication/presentation/auth_controller.dart';
import 'package:ewarrant_mobile/features/credits/data/credits_repository.dart';
import 'package:ewarrant_mobile/features/credits/domain/credit_models.dart';
import 'package:ewarrant_mobile/features/credits/domain/subscription_models.dart';
import 'package:ewarrant_mobile/features/credits/presentation/credits_providers.dart';
import 'package:ewarrant_mobile/features/credits/presentation/subscription_status_screen.dart';
import 'package:ewarrant_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:ewarrant_mobile/features/dashboard/domain/dashboard_models.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/dashboard_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/owner_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/inventory/data/inventory_repository.dart';
import 'package:ewarrant_mobile/features/inventory/domain/inventory_models.dart';
import 'package:ewarrant_mobile/features/inventory/presentation/inventory_controller.dart';
import 'package:ewarrant_mobile/features/inventory/presentation/stock_products_screen.dart';
import 'package:ewarrant_mobile/features/web_session/data/web_session_repository.dart';
import 'package:ewarrant_mobile/features/web_session/domain/web_session_models.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/web_session_providers.dart';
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
  _FakeDashboardRepository({this.stockAccess = false});
  final bool stockAccess;

  @override
  Future<DashboardData> fetchDashboard({int? storeId}) async => DashboardData(
        warrantCount: 5,
        totalSales: 500000,
        stockValue: 1000000,
        smsCredits: 30,
        documentCredits: 10,
        whatsappCredits: 4,
        stockDashboardAccess: stockAccess,
      );
}

class _FakeCreditsRepository implements CreditsRepository {
  @override
  Future<CreditBalancesData> fetchBalances() async =>
      const CreditBalancesData(sms: 30, warrant: 10, whatsapp: 4);

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(
        active: true,
        endsAt: '2027-06-30',
        features: <String>['stock_dashboard', 'public_profile'],
      );
}

class _FakeInventoryRepository implements InventoryRepository {
  @override
  Future<PaginatedListData<StockProductSummary>> listProducts({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async =>
      const PaginatedListData<StockProductSummary>(
        items: <StockProductSummary>[],
        pagination:
            PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
      );

  @override
  Future<StockReceiptResult> createStockReceipt(
    StockReceiptCreateRequest request, {
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();
}

class _RecordingWebSessionRepository implements WebSessionRepository {
  final List<String> requestedModules = <String>[];

  @override
  Future<WebSessionHandoffData> createWebSession({
    required String module,
    String? resource,
  }) async {
    requestedModules.add(module);
    return WebSessionHandoffData(
      validatedUri:
          Uri.parse('https://ewarrant.co.tz/mobile-auth.php?code=test_token'),
      expiresInSeconds: 120,
    );
  }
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

AppConfig _config({required bool enableExternalBillingLinks}) {
  return AppConfig(
    environment: AppEnvironment.production,
    apiBaseUrl: AppConfig.documentedProductionBaseUrl,
    appVariant: AppConfig.defaultAppVariant,
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
    sendTimeout: const Duration(seconds: 5),
    enableDebugLogging: false,
    enableExternalBillingLinks: enableExternalBillingLinks,
  );
}

void main() {
  group('TASK 006H — AppConfig & Play Store Payments Policy Compliance', () {
    test('AppConfig.fromEnvironment defaults to production with external billing links disabled',
        () {
      final config = AppConfig.fromEnvironment();
      expect(config.environment, AppEnvironment.production);
      expect(config.apiBaseUrl, 'https://ewarrant.co.tz/api/v1');
      expect(config.enableDebugLogging, isFalse);
      expect(config.enableExternalBillingLinks, isFalse);
    });

    testWidgets(
      'SubscriptionStatusScreen hides external billing links by default (Play Store mode) and shows neutral compliance note',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                _config(enableExternalBillingLinks: false),
              ),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SubscriptionStatusScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('ACTIVE'), findsOneWidget);
        expect(find.text('Valid until: 2027-06-30'), findsOneWidget);
        expect(
          find.text(
            'Account plans and credit balances are managed via your business web portal.',
          ),
          findsOneWidget,
        );
        expect(find.text('Manage Subscriptions in Web Portal'), findsNothing);
        expect(find.text('Open Credits History in Web Portal'), findsNothing);
      },
    );

    testWidgets(
      'SubscriptionStatusScreen shows confirmation-guarded billing buttons when enableExternalBillingLinks is true',
      (tester) async {
        final webRepo = _RecordingWebSessionRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                _config(enableExternalBillingLinks: true),
              ),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
              webSessionRepositoryProvider.overrideWithValue(webRepo),
              webSessionUrlLauncherProvider.overrideWithValue((_) async => true),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SubscriptionStatusScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Manage Subscriptions in Web Portal'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Manage Subscriptions in Web Portal'));
        await tester.pumpAndSettle();

        expect(find.text('Open External Web Portal'), findsOneWidget);
        await tester.tap(find.text('Continue to Web Portal'));
        await tester.pumpAndSettle();

        expect(webRepo.requestedModules, contains('subscriptions'));
      },
    );

    testWidgets(
      'OwnerModuleHubView routes credits & subscriptions natively without launching external billing in Play Store mode',
      (tester) async {
        final webRepo = _RecordingWebSessionRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                _config(enableExternalBillingLinks: false),
              ),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider
                  .overrideWithValue(_FakeDashboardRepository()),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
              webSessionRepositoryProvider.overrideWithValue(webRepo),
              webSessionUrlLauncherProvider.overrideWithValue((_) async => true),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Manage'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Billing & Plan'));
        await tester.pumpAndSettle();

        // EXTERNAL BILLING badge must NOT appear in Play Store mode
        expect(find.text('EXTERNAL BILLING'), findsNothing);

        // Tapping Credits & History opens native SubscriptionStatusScreen (zero web-session calls!)
        await tester.tap(find.text('Credits & History'));
        await tester.pumpAndSettle();

        expect(find.text('Subscriptions & Credits'), findsOneWidget);
        expect(webRepo.requestedModules, isEmpty);
      },
    );

    testWidgets(
      'StockProductsScreen hides Unlock external billing button when stock is locked in Play Store mode',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                _config(enableExternalBillingLinks: false),
              ),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider
                  .overrideWithValue(_FakeDashboardRepository(stockAccess: false)),
              inventoryRepositoryProvider
                  .overrideWithValue(_FakeInventoryRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const StockProductsScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Stock Dashboard is currently locked for this business.'),
          findsOneWidget,
        );
        expect(find.text('Unlock'), findsNothing);
      },
    );
  });
}
