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

  /// Normalizes a raw request path or URL into a canonical `/api/v1`-relative path.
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
    if (path == '/api/v1') {
      path = '/';
    } else if (path.startsWith('/api/v1/')) {
      path = path.substring('/api/v1'.length);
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
