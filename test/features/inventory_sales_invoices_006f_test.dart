import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/endpoint_policy.dart';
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
import 'package:ewarrant_mobile/features/inventory/data/inventory_repository.dart';
import 'package:ewarrant_mobile/features/inventory/domain/inventory_models.dart';
import 'package:ewarrant_mobile/features/inventory/presentation/inventory_controller.dart';
import 'package:ewarrant_mobile/features/inventory/presentation/stock_products_screen.dart';
import 'package:ewarrant_mobile/features/invoices/data/invoice_repository.dart';
import 'package:ewarrant_mobile/features/invoices/domain/invoice_models.dart';
import 'package:ewarrant_mobile/features/invoices/presentation/create_invoice_screen.dart';
import 'package:ewarrant_mobile/features/invoices/presentation/invoices_controller.dart';
import 'package:ewarrant_mobile/features/sales/data/sales_repository.dart';
import 'package:ewarrant_mobile/features/sales/domain/sales_models.dart';
import 'package:ewarrant_mobile/features/sales/presentation/create_sale_screen.dart';
import 'package:ewarrant_mobile/features/sales/presentation/sales_controller.dart';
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
  _FakeDashboardRepository(this.data);
  final DashboardData data;

  @override
  Future<DashboardData> fetchDashboard({int? storeId}) async => data;
}

class _FakeCreditsRepository implements CreditsRepository {
  @override
  Future<CreditBalancesData> fetchBalances() async =>
      const CreditBalancesData(sms: 10, warrant: 5, whatsapp: 2);

  @override
  Future<SubscriptionStatusData> fetchSubscriptionStatus() async =>
      const SubscriptionStatusData(active: false);
}

class _FakeInventoryRepository implements InventoryRepository {
  _FakeInventoryRepository({this.onList});

  final Future<PaginatedListData<StockProductSummary>> Function()? onList;

  @override
  Future<PaginatedListData<StockProductSummary>> listProducts({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async {
    if (onList != null) return onList!();
    return const PaginatedListData<StockProductSummary>(
      items: <StockProductSummary>[],
      pagination: PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
    );
  }

  @override
  Future<StockReceiptResult> createStockReceipt(
    StockReceiptCreateRequest request, {
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();
}

class _FakeSalesRepository implements SalesRepository {
  _FakeSalesRepository({this.onCreate});

  final Future<CreatedSaleResult> Function(
    CreateSaleRequest request,
    String idempotencyKey,
  )? onCreate;

  @override
  Future<PaginatedListData<SaleSummary>> listSales({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async =>
      const PaginatedListData<SaleSummary>(
        items: <SaleSummary>[],
        pagination:
            PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
      );

  @override
  Future<CreatedSaleResult> createSale(
    CreateSaleRequest request, {
    required String idempotencyKey,
  }) =>
      onCreate!(request, idempotencyKey);
}

class _FakeInvoiceRepository implements InvoiceRepository {
  _FakeInvoiceRepository({this.onCreate});

  final Future<CreatedInvoiceResult> Function(
    CreateInvoiceRequest request,
    String idempotencyKey,
  )? onCreate;

  @override
  Future<PaginatedListData<InvoiceSummary>> listInvoices({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) async =>
      const PaginatedListData<InvoiceSummary>(
        items: <InvoiceSummary>[],
        pagination:
            PaginationMeta(page: 1, perPage: 20, total: 0, totalPages: 0),
      );

  @override
  Future<CreatedInvoiceResult> createInvoice(
    CreateInvoiceRequest request, {
    required String idempotencyKey,
  }) =>
      onCreate!(request, idempotencyKey);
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
      accessToken: 'acc-006f-token',
      refreshToken: 'ref-006f-token',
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
      business: <String, dynamic>{'id': 10, 'name': 'Mlimani Shop'},
      stores: <StoreSummary>[StoreSummary(id: 2, name: 'Branch 2')],
      activeStoreId: 2,
      permissions: <String>['view_stock'],
    ),
  );
}

void main() {
  group('Inventory, Sales & Invoices Models + Repositories (TASK 006F)', () {
    test('StockProductSummary and SaleSummary recursively redact cost/profit keys for Cashiers',
        () {
      final product = StockProductSummary.fromJson(<String, dynamic>{
        'id': 12,
        'product_name': 'Galaxy A55',
        'quantity': 5,
        'selling_price': 700000,
        'buying_price': 550000,
        'batch': <String, dynamic>{
          'lot': 'L-01',
          'purchase_price': 540000,
          'margin': 160000,
        },
      }).redactedForCashier();

      expect(product.extra.containsKey('buying_price'), isFalse);
      final batch = product.extra['batch']! as Map<String, Object?>;
      expect(batch['lot'], 'L-01');
      expect(batch.containsKey('purchase_price'), isFalse);
      expect(batch.containsKey('margin'), isFalse);

      final sale = SaleSummary.fromJson(<String, dynamic>{
        'id': 88,
        'customer_name': 'Juma',
        'total_amount': 700000,
        'profit': 150000,
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Galaxy A55',
            'net_profit': 150000,
            'cost_price': 550000,
          },
        ],
      }).redactedForCashier();

      expect(sale.extra.containsKey('profit'), isFalse);
      final items = sale.extra['items']! as List<Object?>;
      final first = items.first! as Map<String, Object?>;
      expect(first['name'], 'Galaxy A55');
      expect(first.containsKey('net_profit'), isFalse);
      expect(first.containsKey('cost_price'), isFalse);
    });

    test('POST /stock/receipts, POST /sales, POST /invoices enforce UUID Idempotency-Key and omit null store_id',
        () async {
      final captured = <RequestOptions>[];
      final client = await _createAuthenticatedClient((options) async {
        captured.add(options);
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'id': 1, 'number': 'DOC-001'},
          'meta': <String, dynamic>{'request_id': 'req-006f'},
        });
      });

      final keyGen = IdempotencyKeyGenerator();
      final invRepo = ApiInventoryRepository(apiClient: client);
      final salesRepo = ApiSalesRepository(apiClient: client);
      final invoiceRepo = ApiInvoiceRepository(apiClient: client);

      await invRepo.createStockReceipt(
        const StockReceiptCreateRequest(
          storeId: null,
          rows: <StockReceiptRowDraft>[
            StockReceiptRowDraft(productName: 'Charger', quantity: 10),
          ],
        ),
        idempotencyKey: keyGen.generateUuidV4(),
      );

      await salesRepo.createSale(
        const CreateSaleRequest(
          storeId: null,
          rows: <SaleItemDraft>[
            SaleItemDraft(productName: 'Charger', quantity: 2),
          ],
        ),
        idempotencyKey: keyGen.generateUuidV4(),
      );

      await invoiceRepo.createInvoice(
        const CreateInvoiceRequest(
          storeId: null,
          customerName: 'Amina',
          documentType: 'proforma',
          rows: <InvoiceRowDraft>[
            InvoiceRowDraft(
              productName: 'Charger',
              quantity: 2,
              unitPrice: 25000,
            ),
          ],
        ),
        idempotencyKey: keyGen.generateUuidV4(),
      );

      expect(captured, hasLength(3));
      for (final req in captured) {
        expect(req.method, 'POST');
        expect(
          EndpointPolicy.isValidUuid(req.headers['Idempotency-Key']?.toString()),
          isTrue,
        );
        final body = req.data as Map<String, Object?>;
        expect(body.containsKey('store_id'), isFalse);
      }
      expect(captured[0].path, '/stock/receipts');
      expect(captured[1].path, '/sales');
      expect(captured[2].path, '/invoices');
    });
  });

  group('UI Flows — Stock, Sales, Invoices & Native-First Owner Hub', () {
    testWidgets(
      'StockProductsScreen handles Cashier 403 without logout and hides Add Stock FAB without manage_stock_products',
      (tester) async {
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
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
                    stockDashboardAccess: false,
                  ),
                ),
              ),
              inventoryRepositoryProvider.overrideWithValue(
                _FakeInventoryRepository(
                  onList: () async => throw const ForbiddenException(
                    message: 'Stock module is restricted.',
                  ),
                ),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  theme: AppTheme.light,
                  home: const StockProductsScreen(),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Stock Access Restricted'), findsOneWidget);
        expect(find.text('Add Stock Receipt'), findsNothing);
        expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      },
    );

    testWidgets(
      'CreateSaleScreen preserves Idempotency-Key on retry and maps 422 field errors',
      (tester) async {
        final keys = <String>[];
        var attempt = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              salesRepositoryProvider.overrideWithValue(
                _FakeSalesRepository(
                  onCreate: (request, key) async {
                    keys.add(key);
                    attempt++;
                    if (attempt == 1) {
                      throw const NetworkTimeoutException();
                    }
                    if (attempt == 2) {
                      throw const ValidationException(
                        message: 'Validation failed.',
                        fields: <String, List<String>>{
                          'rows.0.product_name': <String>[
                            'Stock product is out of stock.',
                          ],
                        },
                      );
                    }
                    return const CreatedSaleResult(id: '501');
                  },
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CreateSaleScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Stock Product Name *'),
          'Galaxy A55',
        );

        final scrollable = find.byType(Scrollable).first;
        final submitBtn = find.byType(EwPrimaryButton);

        await tester.scrollUntilVisible(submitBtn, 200, scrollable: scrollable);
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(keys, hasLength(1));

        // Retry without edit -> same Idempotency-Key
        await tester.scrollUntilVisible(submitBtn, 200, scrollable: scrollable);
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(keys, hasLength(2));
        expect(keys[1], keys[0]);

        // 422 inline field error visible
        await tester.scrollUntilVisible(
          find.text('Stock product is out of stock.'),
          -200,
          scrollable: scrollable,
        );
        expect(find.text('Stock product is out of stock.'), findsOneWidget);

        // Edit product -> new Idempotency-Key -> success
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Stock Product Name *'),
          'Galaxy A55 (In Stock)',
        );
        await tester.scrollUntilVisible(submitBtn, 200, scrollable: scrollable);
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(keys, hasLength(3));
        expect(keys[2], isNot(keys[0]));
        expect(find.text('Sale Recorded'), findsOneWidget);
      },
    );

    testWidgets(
      'CreateInvoiceScreen submits proforma/receipt with UUID Idempotency-Key and omits null store_id',
      (tester) async {
        CreateInvoiceRequest? capturedReq;
        String? capturedKey;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
              ),
              invoiceRepositoryProvider.overrideWithValue(
                _FakeInvoiceRepository(
                  onCreate: (request, key) async {
                    capturedReq = request;
                    capturedKey = key;
                    return const CreatedInvoiceResult(
                      id: '700',
                      documentNumber: 'RCP-700',
                      documentType: 'receipt',
                    );
                  },
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CreateInvoiceScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('RECEIPT'));
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Customer Name *'),
          'Amina Juma',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Product / Service Name *'),
          'Phone Repair',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Unit Price (TZS) *'),
          '50000',
        );

        final scrollable = find.byType(Scrollable).first;
        final submitBtn = find.byType(EwPrimaryButton);
        await tester.scrollUntilVisible(submitBtn, 200, scrollable: scrollable);
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(capturedReq?.documentType, 'receipt');
        expect(capturedReq?.toJson().containsKey('store_id'), isFalse);
        expect(EndpointPolicy.isValidUuid(capturedKey), isTrue);
        expect(find.text('Document Created'), findsOneWidget);
      },
    );

    testWidgets(
      'OwnerModuleHubView renders clean unified rows without NATIVE badges and navigates natively to StockProductsScreen on tap',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _SeededAuthController(_ownerAuthState()),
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
                    stockDashboardAccess: true,
                  ),
                ),
              ),
              creditsRepositoryProvider
                  .overrideWithValue(_FakeCreditsRepository()),
              inventoryRepositoryProvider.overrideWithValue(
                _FakeInventoryRepository(
                  onList: () async => PaginatedListData<StockProductSummary>(
                    items: <StockProductSummary>[
                      StockProductSummary.fromJson(<String, dynamic>{
                        'id': 1,
                        'name': 'iPhone 15 Pro',
                        'quantity': 4,
                        'selling_price': 2800000,
                      }),
                    ],
                    pagination: const PaginationMeta(
                      page: 1,
                      perPage: 20,
                      total: 1,
                      totalPages: 1,
                    ),
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const OwnerDashboardShell(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Operations'));
        await tester.pumpAndSettle();

        expect(find.text('NATIVE'), findsNothing);
        expect(find.text('LOCKED'), findsNothing);
        expect(find.text('Inventory & Stock'), findsOneWidget);
        await tester.tap(find.text('Inventory & Stock'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Stock Catalog'));
        await tester.pumpAndSettle();

        expect(find.text('iPhone 15 Pro'), findsOneWidget);
      },
    );
  });
}
