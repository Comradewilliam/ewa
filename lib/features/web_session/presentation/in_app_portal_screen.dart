import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../qr_scanner/domain/qr_verification_validator.dart';
import '../domain/web_session_models.dart';
import 'web_session_providers.dart';

/// Optional injectable surface builder so unit and widget tests can render
/// [InAppPortalScreen] deterministically without platform WebView channels.
typedef InAppPortalSurfaceBuilder = Widget Function(
  BuildContext context,
  Uri initialUri,
);

/// Hardened in-app WebView portal keeping all web-backed eWarrant modules,
/// certificate exports, and public QR warrant verifications inside the native
/// application shell.
///
/// Security invariants:
/// - Authenticated mode validates [initialUri] against
///   [WebSessionUrlValidator.validateUri] (`https://ewarrant.co.tz/mobile-auth.php?code=...`).
/// - Public verification mode ([InAppPortalScreen.publicVerification]) validates
///   [initialUri] against [EwarrantQrValidator.parseVerificationUri].
/// - Pins all subsequent WebView navigations strictly to `https://ewarrant.co.tz`
///   via [NavigationDelegate] ([evaluateNavigationUrl]), blocking HTTP,
///   subdomains, external hosts, `javascript:`, and `file:` schemes.
/// - Never logs or displays the raw handoff URL or single-use `code`.
class InAppPortalScreen extends ConsumerStatefulWidget {
  const InAppPortalScreen({
    super.key,
    required this.title,
    required this.initialUri,
    this.moduleKey,
    this.resourceUuid,
  }) : isPublicVerification = false;

  /// Opens a public eWarrant QR verification URL (`https://ewarrant.co.tz/<code|verify?...>`)
  /// inside the origin-pinned in-app WebView portal.
  const InAppPortalScreen.publicVerification({
    super.key,
    required Uri verificationUri,
    this.title = 'Verify Warrant',
  })  : initialUri = verificationUri,
        moduleKey = null,
        resourceUuid = null,
        isPublicVerification = true;

  final String title;
  final Uri initialUri;
  final String? moduleKey;
  final String? resourceUuid;
  final bool isPublicVerification;

  /// Pure-Dart origin-pinning decision function used by [NavigationDelegate].
  static NavigationDecision evaluateNavigationUrl(String? rawUrl) {
    return WebSessionUrlValidator.isAllowedPortalNavigationUrl(rawUrl)
        ? NavigationDecision.navigate
        : NavigationDecision.prevent;
  }

  @override
  ConsumerState<InAppPortalScreen> createState() => _InAppPortalScreenState();
}

class _InAppPortalScreenState extends ConsumerState<InAppPortalScreen> {
  WebViewController? _controller;
  Uri? _validatedInitialUri;
  bool _useFallbackTestSurface = false;
  bool _isLoading = true;
  int _progress = 0;
  bool _hasCompletedFirstPage = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializePortal();
  }

  void _initializePortal() {
    final Uri safeUri;
    if (widget.isPublicVerification) {
      final parsed = EwarrantQrValidator.parseVerificationUri(
        widget.initialUri.toString(),
      );
      if (parsed == null) {
        _isLoading = false;
        _errorMessage = 'This link is not a valid eWarrant verification URL.';
        return;
      }
      safeUri = parsed;
    } else {
      try {
        safeUri = WebSessionUrlValidator.validateUri(widget.initialUri);
      } on AppException catch (error) {
        _isLoading = false;
        _errorMessage = error.message;
        return;
      } catch (_) {
        _isLoading = false;
        _errorMessage = 'Invalid eWarrant portal handoff link.';
        return;
      }
    }

    _validatedInitialUri = safeUri;

    final customSurface = ref.read(inAppPortalSurfaceBuilderProvider);
    if (customSurface != null) {
      _isLoading = false;
      _progress = 100;
      return;
    }

    try {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _progress = progress.clamp(0, 100);
                if (_progress >= 100) {
                  _isLoading = false;
                }
              });
            },
            onPageStarted: (_) {
              if (!mounted) return;
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });
            },
            onPageFinished: (_) {
              if (!mounted) return;
              setState(() {
                _isLoading = false;
                _progress = 100;
                _hasCompletedFirstPage = true;
              });
            },
            onWebResourceError: (error) {
              if (!mounted) return;
              if (error.isForMainFrame == false) return;
              setState(() {
                _isLoading = false;
                _errorMessage =
                    'Unable to load ${widget.title}. Check your internet connection and tap Refresh.';
              });
            },
            onNavigationRequest: (request) {
              final decision =
                  InAppPortalScreen.evaluateNavigationUrl(request.url);
              if (decision == NavigationDecision.prevent && mounted) {
                ScaffoldMessenger.maybeOf(context)
                  ?..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 3),
                      content: Text(
                        'External links outside ewarrant.co.tz are blocked for your security.',
                      ),
                    ),
                  );
              }
              return decision;
            },
          ),
        )
        ..loadRequest(safeUri);

      _controller = controller;
    } catch (_) {
      // Headless widget-test environment without platform WebView channels.
      _useFallbackTestSurface = true;
      _isLoading = false;
      _progress = 100;
    }
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _errorMessage = null;
      _isLoading = true;
      _progress = 15;
    });

    // If the initial single-use handoff failed before establishing a portal
    // session, mint a fresh one-time code rather than replaying a spent code.
    if (!widget.isPublicVerification &&
        !_hasCompletedFirstPage &&
        widget.moduleKey != null) {
      try {
        final fresh = await ref
            .read(webSessionRepositoryProvider)
            .createWebSession(
              module: widget.moduleKey!,
              resource: widget.resourceUuid,
            );
        final safeUri = WebSessionUrlValidator.validateUri(fresh.validatedUri);
        if (!mounted) return;
        _validatedInitialUri = safeUri;
        if (_controller != null) {
          await _controller!.loadRequest(safeUri);
        } else {
          setState(() {
            _isLoading = false;
            _progress = 100;
          });
        }
        return;
      } on AppException catch (error) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = error.message;
        });
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to refresh ${widget.title}. Please try again.';
        });
        return;
      }
    }

    if (_controller != null) {
      try {
        if (!_hasCompletedFirstPage && _validatedInitialUri != null) {
          await _controller!.loadRequest(_validatedInitialUri!);
        } else {
          await _controller!.reload();
        }
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to refresh ${widget.title}. Please try again.';
        });
      }
    } else {
      setState(() {
        _isLoading = false;
        _progress = 100;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final customSurface = ref.watch(inAppPortalSurfaceBuilderProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _handleRefresh,
          ),
        ],
        bottom: _isLoading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: (_progress > 0 && _progress < 100)
                      ? _progress / 100.0
                      : null,
                  minHeight: 3,
                  color: AppColors.secondaryGold,
                  backgroundColor: Colors.white24,
                ),
              )
            : null,
      ),
      body: SafeArea(
        child: _buildPortalBody(context, customSurface),
      ),
    );
  }

  Widget _buildPortalBody(
    BuildContext context,
    InAppPortalSurfaceBuilder? customSurface,
  ) {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: EwErrorStateView(
            title: 'Unable to Load ${widget.title}',
            message: _errorMessage!,
            retryLabel: 'Refresh',
            onRetry: _handleRefresh,
          ),
        ),
      );
    }

    final safeUri = _validatedInitialUri;
    if (safeUri == null) {
      return const EwLoadingIndicator(message: 'Loading...');
    }

    if (customSurface != null) {
      return customSurface(context, safeUri);
    }

    if (_useFallbackTestSurface || _controller == null) {
      return Center(
        child: Text(
          widget.title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    }

    return WebViewWidget(controller: _controller!);
  }
}
