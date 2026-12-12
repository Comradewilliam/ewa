import '../errors/app_exception.dart';

/// Centralized HTTP endpoint security and idempotency policies matching the
/// documented `/api/v1` OpenAPI specification.
class EndpointPolicy {
  const EndpointPolicy({
    required this.normalizedMethod,
    required this.normalizedPath,
    required this.requiresAuth,
    required this.includeAppVariant,
    required this.requiresIdempotencyKey,
    required this.retryAfterAuthRefresh,
  });

  final String normalizedMethod;
  final String normalizedPath;
  final bool requiresAuth;
  final bool includeAppVariant;
  final bool requiresIdempotencyKey;
  final bool retryAfterAuthRefresh;

  static const String approvedApiPrefix = '/api/v1';

  static const Set<String> _safeReadMethods = <String>{
    'GET',
    'HEAD',
    'OPTIONS',
  };

  /// The four documented POST mutations that require a UUID `Idempotency-Key`.
  static const Set<String> idempotentMutationPaths = <String>{
    '/warrants',
    '/stock/receipts',
    '/sales',
    '/invoices',
  };

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Validates that [value] is a non-empty canonical UUID string.
  static bool isValidUuid(String? value) {
    if (value == null) return false;
    return _uuidPattern.hasMatch(value.trim());
  }

  /// Validates that [apiBaseUrl] points to an explicit HTTP(S) origin with the
  /// approved `/api/v1` prefix and no credentials or fragments.
  static Uri validateBaseUrl(String apiBaseUrl) {
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isEmpty) {
      throw const ConfigurationException(
        message: 'API base URL is not configured for the active environment.',
      );
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        !parsed.hasScheme ||
        (parsed.scheme != 'https' && parsed.scheme != 'http') ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty ||
        parsed.hasFragment) {
      throw const ConfigurationException(
        message: 'API base URL must be a valid HTTP(S) origin URL.',
      );
    }

    final normalizedBasePath = parsed.path.replaceFirst(RegExp(r'/+$'), '');
    final hasApprovedPrefix = normalizedBasePath == approvedApiPrefix ||
        normalizedBasePath.endsWith(approvedApiPrefix);
    if (!hasApprovedPrefix) {
      throw const ConfigurationException(
        message: 'API base URL must include the approved /api/v1 prefix.',
      );
    }

    return parsed;
  }

  /// Ensures [rawPath] is a safe relative endpoint path (never an absolute
  /// external URL, protocol-relative URL, or traversal path) resolving cleanly
  /// within [baseUri]'s origin and approved `/api/v1` prefix.
  static Uri validateRequestDestination({
    required Uri baseUri,
    required String rawPath,
  }) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException(
        message: 'Endpoint path must not be empty.',
        code: 'invalid_endpoint_path',
      );
    }

    // Reject control characters, backslashes, protocol-relative prefixes, or fragments.
    if (trimmed.contains(RegExp(r'[\x00-\x1F\x7F\\#]')) ||
        trimmed.startsWith('//')) {
      throw const ValidationException(
        message: 'Suspicious or protocol-relative endpoint paths are rejected.',
        code: 'invalid_endpoint_path',
      );
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        parsed.hasScheme ||
        parsed.hasAuthority ||
        parsed.host.isNotEmpty ||
        parsed.userInfo.isNotEmpty) {
      throw const ValidationException(
        message:
            'Only relative /api/v1 endpoint paths are permitted; external URLs are rejected.',
        code: 'external_url_rejected',
      );
    }

    final qIndex = trimmed.indexOf('?');
    final pathSegment = qIndex == -1 ? trimmed : trimmed.substring(0, qIndex);
    if (pathSegment.contains(RegExp(r'[\s:@]'))) {
      throw const ValidationException(
        message: 'Endpoint path contains disallowed characters.',
        code: 'invalid_endpoint_path',
      );
    }

    final segments = pathSegment
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    if (segments.isEmpty || segments.any((s) => s == '.' || s == '..')) {
      throw const ValidationException(
        message: 'Endpoint path contains invalid or traversal segments.',
        code: 'invalid_endpoint_path',
      );
    }

    final cleanBasePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    final joinedPath = '$cleanBasePath/${segments.join('/')}';
    final resolved = Uri(
      scheme: baseUri.scheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : null,
      path: joinedPath,
      query: parsed.hasQuery ? parsed.query : null,
    );

    if (!isAllowedResolvedUri(baseUri: baseUri, resolvedUri: resolved)) {
      throw const ValidationException(
        message:
            'Resolved destination violates the configured API origin or /api/v1 prefix.',
        code: 'external_url_rejected',
      );
    }

    return resolved;
  }

  /// Verifies that a resolved outgoing request [Uri] stays strictly on the
  /// configured origin and inside the approved `/api/v1` prefix.
  static bool isAllowedResolvedUri({
    required Uri baseUri,
    required Uri resolvedUri,
  }) {
    final cleanBasePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    return resolvedUri.scheme == baseUri.scheme &&
        resolvedUri.host == baseUri.host &&
        resolvedUri.port == baseUri.port &&
        resolvedUri.userInfo.isEmpty &&
        !resolvedUri.hasFragment &&
        resolvedUri.path.startsWith('$cleanBasePath/');
  }

  /// Extracts the `/...` endpoint path + optional query relative to [baseUri].
  static String extractCanonicalRelativeTarget({
    required Uri baseUri,
    required Uri resolvedUri,
  }) {
    final cleanBasePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    final suffix = resolvedUri.path.substring(cleanBasePath.length);
    return resolvedUri.hasQuery ? '$suffix?${resolvedUri.query}' : suffix;
  }

  /// Normalizes a validated relative path into a canonical `/api/v1`-relative path.
  static String normalizePath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) return '/';

    final uri = Uri.tryParse(trimmed);
    var path = uri?.path ?? trimmed;
    if (path.isEmpty) {
      path = '/';
    }
    if (!path.startsWith('/')) {
      path = '/$path';
    }
    if (path == approvedApiPrefix) {
      path = '/';
    } else if (path.startsWith('$approvedApiPrefix/')) {
      path = path.substring(approvedApiPrefix.length);
    }
    while (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return path;
  }

  /// Resolves the authoritative [EndpointPolicy] for [method] and [path].
  static EndpointPolicy resolve({
    required String method,
    required String path,
  }) {
    final normalizedMethod = method.trim().toUpperCase();
    final normalizedPath = normalizePath(path);

    if (normalizedMethod == 'GET' && normalizedPath == '/health') {
      return EndpointPolicy(
        normalizedMethod: normalizedMethod,
        normalizedPath: normalizedPath,
        requiresAuth: false,
        includeAppVariant: false,
        requiresIdempotencyKey: false,
        retryAfterAuthRefresh: false,
      );
    }

    if (normalizedMethod == 'POST' && normalizedPath == '/auth/login') {
      return EndpointPolicy(
        normalizedMethod: normalizedMethod,
        normalizedPath: normalizedPath,
        requiresAuth: false,
        includeAppVariant: true,
        requiresIdempotencyKey: false,
        retryAfterAuthRefresh: false,
      );
    }

    if (normalizedMethod == 'POST' && normalizedPath == '/auth/refresh') {
      return EndpointPolicy(
        normalizedMethod: normalizedMethod,
        normalizedPath: normalizedPath,
        requiresAuth: false,
        includeAppVariant: false,
        requiresIdempotencyKey: false,
        retryAfterAuthRefresh: false,
      );
    }

    if (normalizedMethod == 'POST' && normalizedPath == '/auth/logout') {
      return EndpointPolicy(
        normalizedMethod: normalizedMethod,
        normalizedPath: normalizedPath,
        requiresAuth: true,
        includeAppVariant: false,
        requiresIdempotencyKey: false,
        retryAfterAuthRefresh: false,
      );
    }

    if (normalizedMethod == 'POST' &&
        idempotentMutationPaths.contains(normalizedPath)) {
      return EndpointPolicy(
        normalizedMethod: normalizedMethod,
        normalizedPath: normalizedPath,
        requiresAuth: true,
        includeAppVariant: false,
        requiresIdempotencyKey: true,
        // Documented idempotent mutations may safely retry once after 401 refresh
        // because they carry and preserve a client-supplied UUID Idempotency-Key.
        retryAfterAuthRefresh: true,
      );
    }

    // All other authenticated endpoints default to strict header scoping:
    // - safe reads (GET/HEAD/OPTIONS) may retry once after a 401 token refresh
    // - non-idempotent mutations (POST/PUT/PATCH/DELETE) never auto-replay.
    final isSafeRead = _safeReadMethods.contains(normalizedMethod);
    return EndpointPolicy(
      normalizedMethod: normalizedMethod,
      normalizedPath: normalizedPath,
      requiresAuth: true,
      includeAppVariant: false,
      requiresIdempotencyKey: false,
      retryAfterAuthRefresh: isSafeRead,
    );
  }
}
