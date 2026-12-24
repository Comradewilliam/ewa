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
import 'package:ewarrant_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:ewarrant_mobile/features/dashboard/domain/dashboard_models.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/cashier_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/dashboard_providers.dart';
import 'package:ewarrant_mobile/features/dashboard/presentation/owner_dashboard_shell.dart';
import 'package:ewarrant_mobile/features/qr_scanner/domain/qr_verification_validator.dart';
import 'package:ewarrant_mobile/features/qr_scanner/presentation/qr_scanner_providers.dart';
import 'package:ewarrant_mobile/features/qr_scanner/presentation/qr_scanner_screen.dart';
import 'package:ewarrant_mobile/features/warrants/data/warrant_repository.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_form_models.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_models.dart';
import 'package:ewarrant_mobile/features/warrants/presentation/warrants_controller.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/in_app_portal_screen.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/owner_category_modules_screen.dart';
import 'package:ewarrant_mobile/features/web_session/presentation/web_session_providers.dart';
import 'package:ewarrant_mobile/shared/models/api_envelopes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class _SeededAuthController extends AuthController {
  _SeededAuthController(this._initialState);
  final AuthState _initialState;

  @override
  AuthState build() => _initialState;
}

class _FakeDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardData> fetchDashboard({int? storeId}) async =>
      const DashboardData(
        warrantCount: 15,
        totalSales: 920000,
        stockValue: 3400000,
        smsCredits: 40,
        documentCredits: 10,
        whatsappCredits: 5,
        stockDashboardAccess: true,
      );
}

class _FakeCreditsRepository implements CreditsRepository {
  @override
  Future<CreditBalancesData> fetchBalances() async =>
      const CreditBalancesData(sms: 40, warrant: 10, whatsapp: 5);

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(active: true);
}

class _EmptyWarrantRepository implements WarrantRepository {
  @override
  Future<PaginatedListData<WarrantSummary>> listWarrants({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async =>
      const PaginatedListData<WarrantSummary>(
        items: <WarrantSummary>[],
        pagination:
            PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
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

AuthState _ownerAuthState() => const AuthState.authenticated(
      role: FoundationUserRole.businessOwner,
      isMockSession: false,
      context: UserContext(
        user: <String, dynamic>{
          'id': 1,
          'name': 'William Sadiki',
          'role': 'business_owner',
        },
        business: <String, dynamic>{
          'id': 10,
          'name': 'Mlimani Smart Hub',
        },
        permissions: <String>['create_warrant', 'view_warrants'],
        stores: <StoreSummary>[
          StoreSummary(id: 1, name: 'Main Store'),
        ],
        activeStoreId: 1,
      ),
    );

AuthState _cashierAuthState() => const AuthState.authenticated(
      role: FoundationUserRole.cashier,
      isMockSession: false,
      context: UserContext(
        user: <String, dynamic>{
          'id': 9,
          'name': 'Neema Cashier',
          'role': 'cashier',
        },
        business: <String, dynamic>{
          'id': 10,
          'name': 'Mlimani Smart Hub',
        },
        permissions: <String>['view_warrants', 'create_warrant'],
        stores: <StoreSummary>[
          StoreSummary(id: 1, name: 'Main Store'),
        ],
        activeStoreId: 1,
      ),
    );

void main() {
  group('TASK 006J — EwarrantQrValidator Pure-Dart Security & Normalization', () {
    test('accepts and normalizes all official eWarrant public QR verification link formats', () {
      expect(
        EwarrantQrValidator.parseVerificationUri('ewarrant.co.tz/8556c3f4')
            ?.toString(),
        'https://ewarrant.co.tz/8556c3f4',
      );
      expect(
        EwarrantQrValidator.parseVerificationUri('www.ewarrant.co.tz/8556c3f4')
            ?.toString(),
        'https://ewarrant.co.tz/8556c3f4',
      );
      expect(
        EwarrantQrValidator.parseVerificationUri('https://ewarrant.co.tz/8556c3f4')
            ?.toString(),
        'https://ewarrant.co.tz/8556c3f4',
      );
      expect(
        EwarrantQrValidator.parseVerificationUri('http://ewarrant.co.tz/8556c3f4')
            ?.toString(),
        'https://ewarrant.co.tz/8556c3f4',
      );
      expect(
        EwarrantQrValidator.parseVerificationUri(
          '  https://WWW.EWARRANT.CO.TZ/8556c3f4  ',
        )?.toString(),
        'https://ewarrant.co.tz/8556c3f4',
      );
      expect(
        EwarrantQrValidator.parseVerificationUri(
          'https://ewarrant.co.tz/verify?id=8556c3f4-a04e-4081-9f80-3f57db5acbff',
        )?.toString(),
        'https://ewarrant.co.tz/verify?id=8556c3f4-a04e-4081-9f80-3f57db5acbff',
      );
      expect(
        EwarrantQrValidator.parseVerificationUri(
          'http://www.ewarrant.co.tz/verify.php?code=8556c3f4',
        )?.toString(),
        'https://ewarrant.co.tz/verify.php?code=8556c3f4',
      );
    });

    test('strictly rejects external domains, subdomains, dangerous schemes, /api, /mobile-auth.php, and plain text', () {
      const invalidPayloads = <String?>[
        null,
        '',
        '   ',
        'Hello World',
        '8556c3f4',
        'https://evil.com/8556c3f4',
        'ewarrant.co.tz.evil.com/8556c3f4',
        'https://sub.ewarrant.co.tz/8556c3f4',
        'https://api.ewarrant.co.tz/8556c3f4',
        'https://admin@ewarrant.co.tz/8556c3f4',
        'https://ewarrant.co.tz:8443/8556c3f4',
        'https://ewarrant.co.tz/8556c3f4#frag',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'data:text/html,<script>alert(1)</script>',
        'tel:+255712345678',
        'mailto:support@ewarrant.co.tz',
        'https://ewarrant.co.tz/mobile-auth.php?code=single_use_secret',
        'https://ewarrant.co.tz/api/v1/warrants',
        'https://ewarrant.co.tz/api',
        'https://ewarrant.co.tz/login.php',
        'https://ewarrant.co.tz/verify',
        'https://ewarrant.co.tz/verify?id=',
        'https://ewarrant.co.tz/verify?id=<script>',
        'https://ewarrant.co.tz/',
      ];

      for (final raw in invalidPayloads) {
        expect(
          EwarrantQrValidator.parseVerificationUri(raw),
          isNull,
          reason: 'Expected null for invalid QR payload: $raw',
        );
      }
    });
  });

  group('TASK 006J — Category Cards Drill-Down & Cross-Category Search Bypass', () {
    testWidgets(
      'Operations & Manage render Category Cards, drill into OwnerCategoryModulesScreen, bypass cards when searching, and keep Messaging direct',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(_prodConfig()),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider
                  .overrideWithValue(_FakeDashboardRepository()),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Operations tab -> shows compact Category Cards instead of flat modules
        await tester.tap(find.text('Operations'));
        await tester.pumpAndSettle();

        expect(find.text('Inventory & Stock'), findsOneWidget);
        expect(find.text('Sales & Invoices'), findsOneWidget);
        expect(find.text('Customers'), findsOneWidget);
        // Individual Finance items are not expanded flat on the root Operations tab
        expect(find.text('Expenses'), findsNothing);
        expect(find.text('Finance Ledger'), findsNothing);

        final listScrollable = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text('Finance'),
          120,
          scrollable: listScrollable,
        );
        await tester.ensureVisible(find.text('Finance'));
        await tester.pumpAndSettle();
        expect(find.text('Finance'), findsOneWidget);
        expect(find.text('3 tools'), findsOneWidget);

        // Tap Finance category card -> drills into OwnerCategoryModulesScreen with ONLY Finance modules
        await tester.tap(find.text('Finance'));
        await tester.pumpAndSettle();

        expect(find.byType(OwnerCategoryModulesScreen), findsOneWidget);
        expect(find.text('Expenses'), findsOneWidget);
        expect(find.text('Other Income'), findsOneWidget);
        expect(find.text('Finance Ledger'), findsOneWidget);
        expect(find.text('Stock Catalog'), findsNothing);

        // Pop back to Operations Category Cards
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(OwnerCategoryModulesScreen), findsNothing);

        // Typing in search bar immediately filters & shows direct module items without drill-down
        await tester.enterText(find.byType(TextField), 'Expenses');
        await tester.pumpAndSettle();
        expect(find.widgetWithText(OwnerModuleTile, 'Expenses'), findsOneWidget);
        expect(find.text('3 tools'), findsNothing);

        // Messaging tab -> only 5 modules total, keeps compact direct list
        await tester.tap(find.text('Messaging'));
        await tester.pumpAndSettle();
        expect(find.text('Bulk SMS'), findsOneWidget);
        expect(find.text('WhatsApp Channel'), findsOneWidget);
        expect(find.text('SMS Templates'), findsOneWidget);

        // Manage tab -> shows compact Category Cards
        await tester.tap(find.text('Manage'));
        await tester.pumpAndSettle();
        expect(find.text('Administration'), findsOneWidget);
        expect(find.text('Billing & Plan'), findsOneWidget);
        expect(find.text('Analytics & Feedback'), findsOneWidget);
        expect(find.text('Business Settings'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Support'),
          120,
          scrollable: listScrollable,
        );
        expect(find.text('Support'), findsOneWidget);
      },
    );
  });

  group('TASK 006J — In-App QR Verification Scanner & Entry Points', () {
    testWidgets(
      'OwnerDashboardShell and CashierDashboardShell expose Scan Warrant QR button, handle invalid QRs with SnackBar, and open valid QRs directly in InAppPortalScreen.publicVerification once',
      (tester) async {
        ValueChanged<String?>? emitScan;
        final portalOpenedUris = <Uri>[];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(_prodConfig()),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              dashboardRepositoryProvider
                  .overrideWithValue(_FakeDashboardRepository()),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
              warrantRepositoryProvider
                  .overrideWithValue(_EmptyWarrantRepository()),
              qrScannerSurfaceBuilderProvider.overrideWithValue(
                (context, onRawCodeDetected) {
                  emitScan = onRawCodeDetected;
                  return const ColoredBox(color: Colors.black);
                },
              ),
              inAppPortalSurfaceBuilderProvider.overrideWithValue(
                (context, uri) {
                  portalOpenedUris.add(uri);
                  return Center(child: Text('Verified Portal: $uri'));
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

        // Owner AppBar has 1-tap Scan Warrant QR button
        expect(find.byTooltip('Scan Warrant QR'), findsOneWidget);
        await tester.tap(find.byTooltip('Scan Warrant QR'));
        await tester.pumpAndSettle();

        expect(find.byType(QrScannerScreen), findsOneWidget);
        expect(find.text('Scan Warrant QR'), findsOneWidget);
        expect(
          find.text('Point camera at an eWarrant QR code'),
          findsOneWidget,
        );

        // 1) Invalid QR code -> shows 3s floating SnackBar without opening portal
        emitScan!('https://evil.com/fake-warrant');
        await tester.pumpAndSettle();
        expect(
          find.text('This QR code is not a valid eWarrant verification link.'),
          findsOneWidget,
        );
        expect(find.byType(InAppPortalScreen), findsNothing);

        // 2) Valid schemeless short QR code (simulated burst of 3 duplicate camera frames)
        // -> single-scan lock ensures InAppPortalScreen.publicVerification opens ONCE!
        emitScan!('ewarrant.co.tz/8556c3f4');
        emitScan!('ewarrant.co.tz/8556c3f4');
        emitScan!('ewarrant.co.tz/8556c3f4');
        await tester.pumpAndSettle();

        expect(find.byType(QrScannerScreen), findsNothing);
        expect(find.byType(InAppPortalScreen), findsOneWidget);
        expect(find.text('Verify Warrant'), findsOneWidget);
        expect(
          portalOpenedUris.map((u) => u.toString()).toList(),
          <String>['https://ewarrant.co.tz/8556c3f4'],
        );

        // Tapping Back returns directly to OwnerDashboardShell
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(OwnerDashboardShell), findsOneWidget);

        // Warrants tab also exposes counter-staff Scan QR button
        await tester.tap(find.text('Warrants').last);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Scan QR'), findsOneWidget);
      },
    );

    testWidgets(
      'CashierDashboardShell exposes Scan Warrant QR button and QrScannerErrorView handles permission denial gracefully',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(_prodConfig()),
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_cashierAuthState()),
              ),
              dashboardRepositoryProvider
                  .overrideWithValue(_FakeDashboardRepository()),
              qrScannerSurfaceBuilderProvider.overrideWithValue(
                (context, _) => QrScannerErrorView(
                  errorCode: MobileScannerErrorCode.permissionDenied,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CashierDashboardShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Scan Warrant QR'), findsOneWidget);
        await tester.tap(find.byTooltip('Scan Warrant QR'));
        await tester.pumpAndSettle();

        expect(find.text('Camera Permission Required'), findsOneWidget);
        await tester.tap(find.text('Go Back'));
        await tester.pumpAndSettle();
        expect(find.byType(CashierDashboardShell), findsOneWidget);
      },
    );
  });
}
