import 'package:ewarrant_mobile/core/theme/app_theme.dart';
import 'package:ewarrant_mobile/core/network/connectivity_monitor.dart';
import 'package:ewarrant_mobile/shared/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    );
  }

  group('Shared Widgets', () {
    testWidgets('EwPrimaryButton prevents taps while isLoading is true',
        (tester) async {
      var tapCount = 0;
      await tester.pumpWidget(
        wrap(
          EwPrimaryButton(
            label: 'Save',
            isLoading: true,
            onPressed: () => tapCount++,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      expect(tapCount, 0);
    });

    testWidgets('EwTextField toggles password visibility', (tester) async {
      await tester.pumpWidget(
        wrap(
          const EwTextField(
            label: 'Password',
            obscureText: true,
          ),
        ),
      );

      expect(find.byTooltip('Show password'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('EwErrorStateView renders message and invokes retry',
        (tester) async {
      var retried = false;
      await tester.pumpWidget(
        wrap(
          EwErrorStateView(
            title: 'Network Error',
            message: 'Unable to connect.',
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.text('Network Error'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });

    testWidgets('EwEmptyStateView renders title and action', (tester) async {
      var acted = false;
      await tester.pumpWidget(
        wrap(
          EwEmptyStateView(
            title: 'No Records',
            message: 'Nothing here yet.',
            actionLabel: 'Reload',
            onAction: () => acted = true,
          ),
        ),
      );

      expect(find.text('No Records'), findsOneWidget);
      await tester.tap(find.text('Reload'));
      expect(acted, isTrue);
    });

    testWidgets('EwConnectivityBanner distinguishes interface loss vs unreachable API',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          const EwConnectivityBanner(
            snapshot: NetworkStatusSnapshot(
              interfaceStatus: NetworkInterfaceStatus.none,
              backendStatus: BackendReachabilityStatus.unreachable,
            ),
          ),
        ),
      );
      expect(find.textContaining('No network connection detected'), findsOneWidget);

      await tester.pumpWidget(
        wrap(
          const EwConnectivityBanner(
            snapshot: NetworkStatusSnapshot(
              interfaceStatus: NetworkInterfaceStatus.wifi,
              backendStatus: BackendReachabilityStatus.unreachable,
            ),
          ),
        ),
      );
      expect(
        find.textContaining('eWarrant API is currently unreachable'),
        findsOneWidget,
      );
    });
  });
}
