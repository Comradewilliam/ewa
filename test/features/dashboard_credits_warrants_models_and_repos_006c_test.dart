import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ewarrant_mobile/core/config/app_config.dart';
import 'package:ewarrant_mobile/core/config/app_environment.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/auth_token_refresher.dart';
import 'package:ewarrant_mobile/core/network/dio_client.dart';
import 'package:ewarrant_mobile/core/network/idempotency_key_generator.dart';
import 'package:ewarrant_mobile/core/security/app_logger.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:ewarrant_mobile/features/credits/data/credits_repository.dart';
import 'package:ewarrant_mobile/features/credits/domain/credit_models.dart';
import 'package:ewarrant_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:ewarrant_mobile/features/dashboard/domain/dashboard_models.dart';
import 'package:ewarrant_mobile/features/warrants/data/warrant_repository.dart';
import 'package:ewarrant_mobile/features/warrants/domain/warrant_models.dart';
import 'package:flutter_test/flutter_test.dart';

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
    accessToken: 'acc-006c-token',
    refreshToken: 'ref-006c-token',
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

void main() {
  group('DashboardData parsing', () {
    test('parses complete OpenAPI Dashboard payload accurately', () {
      final data = DashboardData.fromJson(<String, dynamic>{
        'warrant_count': 42,
        'total_sales': 1250000.5,
        'stock_value': 4800000,
        'sms_credits': 150,
        'document_credits': 0,
        'whatsapp_credits': 25,
        'trial_active': true,
        'stock_subscription_active': false,
        'stock_dashboard_access': false,
        'stock_access_model': 'one_time_credit',
      });

      expect(data.warrantCount, 42);
      expect(data.totalSales, 1250000.5);
      expect(data.stockValue, 4800000.0);
      expect(data.smsCredits, 150.0);
      expect(data.documentCredits, 0.0);
      expect(data.whatsappCredits, 25.0);
      expect(data.trialActive, isTrue);
      expect(data.stockSubscriptionActive, isFalse);
      expect(data.stockDashboardAccess, isFalse);
      expect(data.stockAccessModel, 'one_time_credit');
      expect(data.isOutOfDocumentCredits, isTrue);
      expect(data.isStockLocked, isTrue);
    });

    test('handles numeric strings and optional booleans cleanly', () {
      final data = DashboardData.fromJson(<String, dynamic>{
        'warrant_count': '7',
        'total_sales': '350000',
        'stock_value': '0',
        'sms_credits': '10',
        'document_credits': '5',
        'whatsapp_credits': '2',
        'stock_dashboard_access': 1,
      });

      expect(data.warrantCount, 7);
      expect(data.totalSales, 350000.0);
      expect(data.isOutOfDocumentCredits, isFalse);
      expect(data.isStockLocked, isFalse);
      expect(data.trialActive, isFalse);
      expect(data.stockAccessModel, isNull);
    });

    test('throws FormatException when required fields are missing', () {
      expect(
        () => DashboardData.fromJson(<String, dynamic>{
          'warrant_count': 1,
          'total_sales': 100,
        }),
        throwsFormatException,
      );
    });
  });

  group('CreditBalancesData parsing', () {
    test('parses required sms, warrant, and whatsapp balances', () {
      final balances = CreditBalancesData.fromJson(<String, dynamic>{
        'sms': 240,
        'warrant': 12.5,
        'whatsapp': '30',
      });

      expect(balances.sms, 240.0);
      expect(balances.warrant, 12.5);
      expect(balances.whatsapp, 30.0);
      expect(balances.isOutOfWarrantCredits, isFalse);
    });

    test('throws FormatException when a required credit balance is missing', () {
      expect(
        () => CreditBalancesData.fromJson(<String, dynamic>{
          'sms': 10,
          'warrant': 5,
        }),
        throwsFormatException,
      );
    });
  });

  group('Defensive WarrantSummary parsing & Cashier redaction', () {
    test('parses flat and alias keys while preserving unknown fields in extra', () {
      final item = WarrantSummary.fromJson(<String, dynamic>{
        'id': 10860,
        'uuid': '123e4567-e89b-12d3-a456-426614174000',
        'hash_code': 'a1b2c3d4',
        'customer_name': 'Amina Juma',
        'phone': '255712000111',
        'product_name': 'Samsung Galaxy A55',
        'serial_number': '356789012345678',
        'unit_price': '750000',
        'status': 'active',
        'issued_at': '2026-12-10T09:30:00Z',
        'expires_at': '2027-12-10T09:30:00Z',
        'store_name': 'Kariakoo Branch',
        'buying_price': 610000,
        'purchase_price': 605000,
        'profit': 140000,
      });

      expect(item.id, '10860');
      expect(item.uuid, '123e4567-e89b-12d3-a456-426614174000');
      expect(item.warrantHashCode, 'a1b2c3d4');
      expect(item.displayReference, 'a1b2c3d4');
      expect(item.customerName, 'Amina Juma');
      expect(item.phone, '255712000111');
      expect(item.productName, 'Samsung Galaxy A55');
      expect(item.serialNumber, '356789012345678');
      expect(item.price, 750000.0);
      expect(item.status, 'active');
      expect(item.issuedAt, DateTime.utc(2026, 12, 10, 9, 30));
      expect(item.expiresAt, DateTime.utc(2027, 12, 10, 9, 30));
      expect(item.extra['store_name'], 'Kariakoo Branch');
      expect(item.extra['buying_price'], 610000);

      final redacted = item.redactedForCashier();
      expect(redacted.extra['store_name'], 'Kariakoo Branch');
      expect(redacted.extra.containsKey('buying_price'), isFalse);
      expect(redacted.extra.containsKey('purchase_price'), isFalse);
      expect(redacted.extra.containsKey('profit'), isFalse);
      expect(redacted.customerName, 'Amina Juma');
      expect(redacted.price, 750000.0);
    });

    test('never crashes on empty or nested payload with missing optional keys', () {
      final minimal = WarrantSummary.fromJson(<String, dynamic>{});
      expect(minimal.id, isNull);
      expect(minimal.customerName, isNull);
      expect(minimal.displayReference, 'Unassigned');
      expect(minimal.extra, isEmpty);

      final nested = WarrantSummary.fromJson(<String, dynamic>{
        'customer': <String, dynamic>{'name': 'Nested Buyer', 'phone': '0711000222'},
        'product': <String, dynamic>{'name': 'HP EliteBook'},
        'issued_at': '14 Dec 2026',
      });
      expect(nested.customerName, 'Nested Buyer');
      expect(nested.phone, '0711000222');
      expect(nested.productName, 'HP EliteBook');
      expect(nested.issuedAt, isNull);
      expect(nested.issuedAtRaw, '14 Dec 2026');
    });
  });

  group('Read-only repositories over hardened ApiClient', () {
    test('ApiDashboardRepository sends GET /dashboard with store_id and Bearer auth only',
        () async {
      RequestOptions? captured;
      final client = await _createAuthenticatedClient((options) async {
        captured = options;
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'warrant_count': 15,
            'total_sales': 500000,
            'stock_value': 900000,
            'sms_credits': 40,
            'document_credits': 12,
            'whatsapp_credits': 8,
            'trial_active': false,
            'stock_subscription_active': true,
            'stock_dashboard_access': true,
          },
          'meta': <String, dynamic>{'request_id': 'req-dash-1'},
        });
      });

      final repo = ApiDashboardRepository(apiClient: client);
      final data = await repo.fetchDashboard(storeId: 3);

      expect(captured?.method, 'GET');
      expect(captured?.path, '/dashboard');
      expect(captured?.queryParameters['store_id'], 3);
      expect(captured?.headers['Authorization'], 'Bearer acc-006c-token');
      expect(captured?.headers.containsKey('X-App-Variant'), isFalse);
      expect(captured?.headers.containsKey('Idempotency-Key'), isFalse);
      expect(data.warrantCount, 15);
      expect(data.stockDashboardAccess, isTrue);
    });

    test('ApiCreditsRepository fetches GET /credits/balances', () async {
      RequestOptions? captured;
      final client = await _createAuthenticatedClient((options) async {
        captured = options;
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'sms': 50, 'warrant': 4, 'whatsapp': 11},
          'meta': <String, dynamic>{'request_id': 'req-cred-1'},
        });
      });

      final repo = ApiCreditsRepository(apiClient: client);
      final balances = await repo.fetchBalances();

      expect(captured?.method, 'GET');
      expect(captured?.path, '/credits/balances');
      expect(balances.sms, 50);
      expect(balances.warrant, 4);
      expect(balances.whatsapp, 11);
    });

    test('ApiWarrantRepository forwards pagination, search, store_id and maps 403',
        () async {
      RequestOptions? captured;
      final client = await _createAuthenticatedClient((options) async {
        captured = options;
        if (options.queryParameters['search'] == 'forbidden') {
          return _jsonResponse(403, <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': 'forbidden',
              'message': 'Permission View Warrants is required.',
            },
            'meta': <String, dynamic>{'request_id': 'req-w-403'},
          });
        }
        return _jsonResponse(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'items': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'hash_code': 'abcd1234',
                'customer_name': 'Juma Ali',
                'product_name': 'iPhone 15',
                'status': 'active',
              },
            ],
            'pagination': <String, dynamic>{
              'page': 2,
              'per_page': 20,
              'total': 25,
              'total_pages': 2,
            },
          },
          'meta': <String, dynamic>{'request_id': 'req-w-1'},
        });
      });

      final repo = ApiWarrantRepository(apiClient: client);
      final page = await repo.listWarrants(
        page: 2,
        perPage: 20,
        search: 'iPhone',
        storeId: 2,
      );

      expect(captured?.method, 'GET');
      expect(captured?.path, '/warrants');
      expect(captured?.queryParameters, <String, dynamic>{
        'page': 2,
        'per_page': 20,
        'search': 'iPhone',
        'store_id': 2,
      });
      expect(page.items, hasLength(1));
      expect(page.items.first.customerName, 'Juma Ali');
      expect(page.pagination.total, 25);

      await expectLater(
        repo.listWarrants(search: 'forbidden'),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });
}
