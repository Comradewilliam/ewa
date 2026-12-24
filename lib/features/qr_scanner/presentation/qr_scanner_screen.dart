import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../web_session/presentation/in_app_portal_screen.dart';
import '../domain/qr_verification_validator.dart';
import 'qr_scanner_providers.dart';

/// Full-screen in-app QR scanner verifying official eWarrant warranty QR codes
/// and opening them directly inside [InAppPortalScreen.publicVerification].
class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  /// Cooldown duration preventing repeated toasts when pointing at a non-eWarrant QR.
  static const Duration invalidQrToastCooldown = Duration(seconds: 3);

  /// Display duration of the invalid-QR floating SnackBar.
  static const Duration invalidQrToastDuration = Duration(seconds: 3);

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  MobileScannerController? _controller;
  bool _hasHandledValidScan = false;
  bool _fallbackTorchOn = false;
  DateTime? _lastInvalidToastAt;

  @override
  void initState() {
    super.initState();
    final customSurface = ref.read(qrScannerSurfaceBuilderProvider);
    if (customSurface == null) {
      _controller = MobileScannerController(
        formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.normal,
      );
    }
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    super.dispose();
  }

  void _onBarcodeCapture(BarcodeCapture capture) {
    if (_hasHandledValidScan) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _handleRawQrValue(raw);
        if (_hasHandledValidScan) return;
      }
    }
  }

  void _handleRawQrValue(String? rawValue) {
    if (_hasHandledValidScan || !mounted) return;
    if (rawValue == null || rawValue.trim().isEmpty) return;

    final verifiedUri = EwarrantQrValidator.parseVerificationUri(rawValue);
    if (verifiedUri != null) {
      _hasHandledValidScan = true;
      final controller = _controller;
      if (controller != null) {
        unawaited(controller.stop().catchError((Object _) {}));
      }
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => InAppPortalScreen.publicVerification(
            verificationUri: verifiedUri,
            title: 'Verify Warrant',
          ),
        ),
      );
      return;
    }

    final now = ref.read(clockProvider)();
    if (_lastInvalidToastAt != null &&
        now.difference(_lastInvalidToastAt!) <
            QrScannerScreen.invalidQrToastCooldown) {
      return;
    }
    _lastInvalidToastAt = now;

    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: QrScannerScreen.invalidQrToastDuration,
          backgroundColor: AppColors.error,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Row(
            children: [
              Icon(
                Icons.qr_code_2_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'This QR code is not a valid eWarrant verification link.',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller != null) {
      try {
        await controller.toggleTorch();
      } catch (_) {
        // Ignore if device lacks torch hardware.
      }
      return;
    }
    setState(() => _fallbackTorchOn = !_fallbackTorchOn);
  }

  @override
  Widget build(BuildContext context) {
    final customSurface = ref.watch(qrScannerSurfaceBuilderProvider);
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Scan Warrant QR'),
        actions: [
          if (controller != null)
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller,
              builder: (context, state, _) {
                final isOn = state.torchState == TorchState.on;
                final unavailable = state.torchState == TorchState.unavailable &&
                    state.isInitialized;
                return IconButton(
                  tooltip: 'Toggle flash',
                  icon: Icon(
                    isOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    color: isOn ? AppColors.secondaryGold : Colors.white,
                  ),
                  onPressed: unavailable ? null : _toggleTorch,
                );
              },
            )
          else
            IconButton(
              tooltip: 'Toggle flash',
              icon: Icon(
                _fallbackTorchOn
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                color:
                    _fallbackTorchOn ? AppColors.secondaryGold : Colors.white,
              ),
              onPressed: _toggleTorch,
            ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (customSurface != null)
              customSurface(context, _handleRawQrValue)
            else if (controller != null)
              MobileScanner(
                controller: controller,
                onDetect: _onBarcodeCapture,
                errorBuilder: (context, error) => QrScannerErrorView(
                  errorCode: error.errorCode,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
              ),
            IgnorePointer(
              child: _QrScanOverlay(),
            ),
          ],
        ),
      ),
    );
  }
}

/// User-friendly fallback view rendered when camera permission is denied or
/// camera hardware is unavailable.
class QrScannerErrorView extends StatelessWidget {
  const QrScannerErrorView({
    super.key,
    required this.errorCode,
    required this.onBack,
  });

  final MobileScannerErrorCode errorCode;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isPermissionDenied =
        errorCode == MobileScannerErrorCode.permissionDenied;
    final title = isPermissionDenied
        ? 'Camera Permission Required'
        : 'Camera Unavailable';
    final message = isPermissionDenied
        ? 'Allow camera access in your device settings to scan and verify eWarrant QR codes.'
        : 'Camera scanning is not available on this device right now.';

    return ColoredBox(
      color: AppColors.scaffoldBackground,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: EwErrorStateView(
            title: title,
            message: message,
            icon: isPermissionDenied
                ? Icons.no_photography_outlined
                : Icons.videocam_off_outlined,
            retryLabel: 'Go Back',
            onRetry: onBack,
          ),
        ),
      ),
    );
  }
}

class _QrScanOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 248,
          height: 248,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.secondaryGold,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 16,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primaryNavyDark.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.secondaryGold,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Point camera at an eWarrant QR code',
                style: textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
