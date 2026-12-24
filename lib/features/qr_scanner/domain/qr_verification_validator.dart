/// Strict pure-Dart validator and normalizer for public eWarrant QR verification links.
///
/// Supported real-world formats:
/// 1. Short verification links (with or without scheme / `www.`):
///    - `ewarrant.co.tz/8556c3f4`
///    - `www.ewarrant.co.tz/8556c3f4`
///    - `http://ewarrant.co.tz/8556c3f4`
///    - `https://ewarrant.co.tz/8556c3f4`
///    -> Normalized to `https://ewarrant.co.tz/8556c3f4`
/// 2. Full verification links:
///    - `https://ewarrant.co.tz/verify?id=8556c3f4-a04e-4081-9f80-3f57db5acbff`
///    - `https://ewarrant.co.tz/verify.php?code=8556c3f4`
///    (requiring a non-empty `id`, `code`, or `hash` query parameter)
///    -> Normalized to `https://ewarrant.co.tz/verify?...`
///
/// Security rejection invariants:
/// - Rejects all external domains, subdomains (except `www.ewarrant.co.tz` which
///   is normalized to `ewarrant.co.tz`), IP addresses, non-default ports,
///   `userInfo`, fragments, control characters, and backslashes.
/// - Rejects `javascript:`, `file:`, `data:`, `tel:`, `mailto:`, `/api/...`,
///   `/mobile-auth.php`, and arbitrary paths or plain text.
class EwarrantQrValidator {
  const EwarrantQrValidator._();

  static const String canonicalScheme = 'https';
  static const String canonicalHost = 'ewarrant.co.tz';
  static const String wwwHost = 'www.ewarrant.co.tz';

  static final RegExp _controlOrSpacePattern = RegExp(r'[\x00-\x1F\x7F\s\\]');
  static final RegExp _anySchemePattern =
      RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:');
  static final RegExp _httpOrHttpsPrefixPattern =
      RegExp(r'^https?://', caseSensitive: false);
  static final RegExp _schemelessDomainPrefixPattern =
      RegExp(r'^(?:www\.)?ewarrant\.co\.tz/', caseSensitive: false);

  /// Short-code path segment:
  /// - 6–32 hex characters (e.g. live 8-char hex `8556c3f4`), OR
  /// - Canonical 36-char UUID, OR
  /// - `warrant-<digits>`.
  static final RegExp _shortCodeSegmentPattern = RegExp(
    r'^(?:[a-fA-F0-9]{6,32}|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}|warrant-[0-9]{1,12})$',
  );

  static final RegExp _safeQueryTokenPattern =
      RegExp(r'^[a-zA-Z0-9\-_]{4,64}$');
  static final RegExp _safeQueryKeyPattern = RegExp(r'^[a-zA-Z0-9_]{1,32}$');
  static final RegExp _safeQueryValuePattern =
      RegExp(r'^[a-zA-Z0-9\-_.]{1,128}$');

  /// Parses and normalizes [raw] into a pinned `https://ewarrant.co.tz/...`
  /// verification [Uri], or returns `null` if [raw] is not a valid public
  /// eWarrant verification link.
  static Uri? parseVerificationUri(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.length > 512) return null;

    if (_controlOrSpacePattern.hasMatch(trimmed)) {
      return null;
    }

    final String candidate;
    final bool wasHttp;
    if (_anySchemePattern.hasMatch(trimmed)) {
      if (!_httpOrHttpsPrefixPattern.hasMatch(trimmed)) {
        return null;
      }
      candidate = trimmed;
      wasHttp = trimmed.toLowerCase().startsWith('http://');
    } else {
      if (!_schemelessDomainPrefixPattern.hasMatch(trimmed)) {
        return null;
      }
      candidate = 'https://$trimmed';
      wasHttp = false;
    }

    final parsed = Uri.tryParse(candidate);
    if (parsed == null) return null;

    if (parsed.userInfo.isNotEmpty || parsed.hasFragment) {
      return null;
    }

    final lowerHost = parsed.host.toLowerCase();
    if (lowerHost != canonicalHost && lowerHost != wwwHost) {
      return null;
    }

    if (parsed.hasPort) {
      final allowedPort = wasHttp ? (parsed.port == 80 || parsed.port == 443) : parsed.port == 443;
      if (!allowedPort) {
        return null;
      }
    }

    final path = parsed.path;
    if (path.isEmpty || !path.startsWith('/') || path.startsWith('//')) {
      return null;
    }

    final lowerPath = path.toLowerCase();
    if (lowerPath == '/api' ||
        lowerPath.startsWith('/api/') ||
        lowerPath == '/mobile-auth.php') {
      return null;
    }

    // Format 1: Full verification path (`/verify` or `/verify.php`)
    if (lowerPath == '/verify' || lowerPath == '/verify.php') {
      if (!parsed.hasQuery) return null;
      final params = parsed.queryParameters;
      final primaryToken =
          params['id'] ?? params['code'] ?? params['hash'];
      if (primaryToken == null ||
          !_safeQueryTokenPattern.hasMatch(primaryToken.trim())) {
        return null;
      }
      final normalizedParams = <String, String>{};
      for (final entry in params.entries) {
        final key = entry.key.trim();
        final value = entry.value.trim();
        if (!_safeQueryKeyPattern.hasMatch(key) ||
            !_safeQueryValuePattern.hasMatch(value)) {
          return null;
        }
        normalizedParams[key] = value;
      }
      return Uri(
        scheme: canonicalScheme,
        host: canonicalHost,
        path: lowerPath == '/verify.php' ? '/verify.php' : '/verify',
        queryParameters: normalizedParams,
      );
    }

    // Format 2: Short verification link (`/<short_code>`)
    if (parsed.pathSegments.length == 1 && !parsed.hasQuery) {
      final segment = parsed.pathSegments.single;
      if (!path.endsWith('/') && _shortCodeSegmentPattern.hasMatch(segment)) {
        return Uri(
          scheme: canonicalScheme,
          host: canonicalHost,
          path: '/$segment',
        );
      }
    }

    return null;
  }
}
