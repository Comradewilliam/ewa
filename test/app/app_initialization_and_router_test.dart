import 'package:ewarrant_mobile/app/app.dart';
import 'package:ewarrant_mobile/core/theme/app_colors.dart';
import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/core/theme/app_typography.dart';
import 'package:ewarrant_mobile/core/network/connectivity_monitor.dart';
import 'package:ewarrant_mobile/core/config/core_providers.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class _FakeStorage implements SecureStorageService {
  TokenData? _tokens;

  @override
  Future<void> clearTokens() async => _tokens = null;

  @override
  Future<TokenData?> readTokens() async => _tokens;

  @override
  Future<void> replaceTokensAtomically(TokenData tokens) async =>
      _tokens = tokens;
}

class _FakeConnectivityAdapter implements NetworkConnectivityAdapter {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      const <ConnectivityResult>[ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream<List<ConnectivityResult>>.empty();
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
    Widget buildTestApp() {
      return ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(_FakeStorage()),
          connectivityMonitorProvider.overrideWithValue(
            ConnectivityMonitor(adapter: _FakeConnectivityAdapter()),
          ),
        ],
        child: const EwarrantApp(),
      );
    }

    testWidgets('boots from Splash into Login screen', (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Sign in to your account'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('shows authentication notice on login submit in foundation phase',
        (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        '255712345678',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret123',
      );

      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text('Authentication Notice'), findsOneWidget);
      expect(find.textContaining('Live authentication is disabled'), findsOneWidget);
    });

    testWidgets('navigates to Owner mock shell and logs out cleanly',
        (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final ownerBtn = find.text('Preview Business Owner Shell');
      await tester.ensureVisible(ownerBtn);
      await tester.tap(ownerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Owner Dashboard'), findsOneWidget);
      expect(find.textContaining('MOCK DATA'), findsOneWidget);

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to your account'), findsOneWidget);
    });

    testWidgets('navigates to Cashier mock shell and logs out cleanly',
        (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cashierBtn = find.text('Preview Cashier Shell');
      await tester.ensureVisible(cashierBtn);
      await tester.tap(cashierBtn);
      await tester.pumpAndSettle();

      expect(find.text('Cashier Dashboard'), findsOneWidget);
      expect(find.textContaining('MOCK DATA'), findsOneWidget);

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to your account'), findsOneWidget);
    });
  });
}
