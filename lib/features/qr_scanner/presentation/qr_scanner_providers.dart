import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Injectable camera surface builder allowing widget tests to simulate valid,
/// invalid, or permission-denied QR scanner states deterministically without
/// physical camera hardware channels.
typedef QrScannerSurfaceBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String?> onRawCodeDetected,
);

final qrScannerSurfaceBuilderProvider =
    Provider<QrScannerSurfaceBuilder?>((ref) => null);
