import '../../../core/errors/app_exception.dart';

/// Hub tabs inside `OwnerDashboardShell` that group the 40 official web-session
/// module handoffs.
enum WebSessionHubTab {
  operations,
  messaging,
  manage,
}

/// Typed descriptor for one of the 40 official `POST /api/v1/auth/web-session`
/// module keys defined in `ewarrant-openapi.yaml`.
class WebSessionModuleDescriptor {
  const WebSessionModuleDescriptor({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.section,
    this.hubTab,
    this.requiresResourceUuid = false,
    this.isBillingSensitive = false,
    this.requiresStockAccess = false,
  });

  final String key;
  final String title;
  final String subtitle;
  final String section;
  final WebSessionHubTab? hubTab;
  final bool requiresResourceUuid;
  final bool isBillingSensitive;
  final bool requiresStockAccess;
}

/// Complete catalog of all 40 official `POST /api/v1/auth/web-session` modules.
class WebSessionCatalog {
  const WebSessionCatalog._();

  static const List<WebSessionModuleDescriptor> allModules =
      <WebSessionModuleDescriptor>[
    // Contextual / core modules (launched from Home or Warrant cards)
    WebSessionModuleDescriptor(
      key: 'dashboard',
      title: 'Web Dashboard',
      subtitle: 'Open full executive dashboard',
      section: 'Core',
    ),
    WebSessionModuleDescriptor(
      key: 'view-warrant',
      title: 'View / Export Warrant',
      subtitle: 'Inspect certificate and export PDF/PNG',
      section: 'Warrants',
      requiresResourceUuid: true,
    ),

    // Operations tab — Inventory & Stock
    WebSessionModuleDescriptor(
      key: 'stock-dashboard',
      title: 'Stock Dashboard',
      subtitle: 'Inventory overview and stock metrics',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),
    WebSessionModuleDescriptor(
      key: 'stock',
      title: 'Stock Catalog',
      subtitle: 'Manage products and stock levels',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),
    WebSessionModuleDescriptor(
      key: 'stock-receipts',
      title: 'Stock Receipts',
      subtitle: 'Record incoming inventory batches',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),
    WebSessionModuleDescriptor(
      key: 'stock-take',
      title: 'Stock Take',
      subtitle: 'Physical inventory counts and adjustments',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),
    WebSessionModuleDescriptor(
      key: 'stock-transfers',
      title: 'Stock Transfers',
      subtitle: 'Move stock between store branches',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),
    WebSessionModuleDescriptor(
      key: 'stock-transfer-history',
      title: 'Transfer History',
      subtitle: 'Audit past inter-store stock transfers',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),
    WebSessionModuleDescriptor(
      key: 'stock-reports',
      title: 'Stock Reports',
      subtitle: 'Inventory valuation and Mkeka reports',
      section: 'Inventory & Stock',
      hubTab: WebSessionHubTab.operations,
      requiresStockAccess: true,
    ),

    // Operations tab — Sales & Invoices
    WebSessionModuleDescriptor(
      key: 'sales',
      title: 'Sales & Quick Sale',
      subtitle: 'View and record stock-backed sales',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'pending-sales',
      title: 'Pending Sales',
      subtitle: 'Review and complete pending orders',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'invoices',
      title: 'Invoices & Receipts',
      subtitle: 'Manage invoices, receipts, and proformas',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'create-invoice',
      title: 'Create Invoice',
      subtitle: 'Issue a new invoice, receipt, or proforma',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'purchases',
      title: 'Purchases',
      subtitle: 'Track supplier purchase records',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'pre-purchases',
      title: 'Pre-Purchases',
      subtitle: 'Review and approve pre-purchase requests',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'returns',
      title: 'Product Returns',
      subtitle: 'Process customer product returns',
      section: 'Sales & Invoices',
      hubTab: WebSessionHubTab.operations,
    ),

    // Operations tab — Customers
    WebSessionModuleDescriptor(
      key: 'customers',
      title: 'Customers Directory',
      subtitle: 'Manage customer profiles and history',
      section: 'Customers',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'google-contacts',
      title: 'Google Contacts',
      subtitle: 'Sync and import Google Contacts',
      section: 'Customers',
      hubTab: WebSessionHubTab.operations,
    ),

    // Operations tab — Warrants
    WebSessionModuleDescriptor(
      key: 'create-warrant',
      title: 'Create Warrant',
      subtitle: 'Issue a new electronic warranty certificate',
      section: 'Warrants',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'warrants',
      title: 'Warrants Portal',
      subtitle: 'Full web warrants list, edit, void, and import',
      section: 'Warrants',
      hubTab: WebSessionHubTab.operations,
    ),

    // Operations tab — Finance
    WebSessionModuleDescriptor(
      key: 'expenses',
      title: 'Expenses',
      subtitle: 'Record and track business expenses',
      section: 'Finance',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'other-income',
      title: 'Other Income',
      subtitle: 'Log non-sales business income',
      section: 'Finance',
      hubTab: WebSessionHubTab.operations,
    ),
    WebSessionModuleDescriptor(
      key: 'finance',
      title: 'Finance Ledger',
      subtitle: 'Consolidated financial entries overview',
      section: 'Finance',
      hubTab: WebSessionHubTab.operations,
    ),

    // Messaging tab
    WebSessionModuleDescriptor(
      key: 'sms',
      title: 'Bulk SMS',
      subtitle: 'Compose and send customer SMS campaigns',
      section: 'Channels',
      hubTab: WebSessionHubTab.messaging,
    ),
    WebSessionModuleDescriptor(
      key: 'whatsapp',
      title: 'WhatsApp Channel',
      subtitle: 'View WhatsApp status and customer replies',
      section: 'Channels',
      hubTab: WebSessionHubTab.messaging,
    ),
    WebSessionModuleDescriptor(
      key: 'sms-templates',
      title: 'SMS Templates',
      subtitle: 'Customize automated warranty SMS messages',
      section: 'SMS Configuration',
      hubTab: WebSessionHubTab.messaging,
    ),
    WebSessionModuleDescriptor(
      key: 'sms-logs',
      title: 'SMS Logs',
      subtitle: 'Inspect delivery status and retry failed SMS',
      section: 'SMS Configuration',
      hubTab: WebSessionHubTab.messaging,
    ),
    WebSessionModuleDescriptor(
      key: 'sender-id',
      title: 'Sender ID',
      subtitle: 'Request and manage custom SMS Sender IDs',
      section: 'SMS Configuration',
      hubTab: WebSessionHubTab.messaging,
    ),

    // Manage tab
    WebSessionModuleDescriptor(
      key: 'stores',
      title: 'Stores & Branches',
      subtitle: 'Manage branches, store logos, and merges',
      section: 'Administration',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'cashiers',
      title: 'Cashiers & Staff',
      subtitle: 'Manage staff accounts and 23 permissions',
      section: 'Administration',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'credits',
      title: 'Credits & History',
      subtitle: 'View credit ledger and manage top-ups',
      section: 'Billing & Plan',
      hubTab: WebSessionHubTab.manage,
      isBillingSensitive: true,
    ),
    WebSessionModuleDescriptor(
      key: 'subscriptions',
      title: 'Credit Packages',
      subtitle: 'View plans and subscription entitlements',
      section: 'Billing & Plan',
      hubTab: WebSessionHubTab.manage,
      isBillingSensitive: true,
    ),
    WebSessionModuleDescriptor(
      key: 'reports',
      title: 'Warrant Reports',
      subtitle: 'Analytics charts and CSV exports',
      section: 'Analytics & Feedback',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'reviews',
      title: 'Customer Reviews',
      subtitle: 'Monitor ratings and follow-up requests',
      section: 'Analytics & Feedback',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'activity',
      title: 'Activity Logs',
      subtitle: 'Chronological business audit trail',
      section: 'Analytics & Feedback',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'public-profile',
      title: 'Public Business Profile',
      subtitle: 'Configure public business listing',
      section: 'Business Settings',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'profile',
      title: 'Business Settings',
      subtitle: 'Profile, logo, preferences, and visibility',
      section: 'Business Settings',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'warranty-terms',
      title: 'Warrant Terms',
      subtitle: 'Edit default warranty terms and conditions',
      section: 'Business Settings',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'warrant-periods',
      title: 'Warrant Periods',
      subtitle: 'Configure preset and custom durations',
      section: 'Business Settings',
      hubTab: WebSessionHubTab.manage,
    ),
    WebSessionModuleDescriptor(
      key: 'support',
      title: 'Support Chat',
      subtitle: 'Message eWarrant support team',
      section: 'Support',
      hubTab: WebSessionHubTab.manage,
    ),
  ];

  static final Set<String> officialModuleKeys = Set<String>.unmodifiable(
    allModules.map((module) => module.key),
  );

  static WebSessionModuleDescriptor? findByKey(String key) {
    for (final module in allModules) {
      if (module.key == key) return module;
    }
    return null;
  }

  static List<WebSessionModuleDescriptor> modulesForTab(WebSessionHubTab tab) {
    return allModules
        .where((module) => module.hubTab == tab)
        .toList(growable: false);
  }
}

/// Validated, ephemeral single-use web-session handoff returned by
/// `POST /api/v1/auth/web-session`.
///
/// Security: Never cache or persist instances, and never expose the raw URI or
/// `code` token via [toString].
class WebSessionHandoffData {
  const WebSessionHandoffData({
    required this.validatedUri,
    required this.expiresInSeconds,
  });

  final Uri validatedUri;
  final int expiresInSeconds;

  @override
  String toString() =>
      'WebSessionHandoffData(expiresInSeconds: $expiresInSeconds, uri: [REDACTED])';
}

/// Strict URL pinner for `POST /api/v1/auth/web-session` handoff links.
///
/// Enforces:
/// - `https` scheme only
/// - Exact host `ewarrant.co.tz` (no subdomains, no external hosts)
/// - Default HTTPS port only
/// - No `userInfo` or `#fragment`
/// - Exact path `/mobile-auth.php`
/// - Non-empty `code` query parameter
/// - Zero token/URL leakage in thrown [ValidationException] messages
class WebSessionUrlValidator {
  const WebSessionUrlValidator._();

  static const String expectedScheme = 'https';
  static const String expectedHost = 'ewarrant.co.tz';
  static const String expectedPath = '/mobile-auth.php';

  static Uri validateAndParse(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      throw const ValidationException(
        message: 'Web-session handoff response did not include a launch URL.',
        code: 'invalid_web_session_url',
      );
    }

    final trimmed = rawUrl.trim();
    if (trimmed.contains(RegExp(r'[\x00-\x1F\x7F\s\\]'))) {
      throw const ValidationException(
        message: 'Web-session handoff URL contained disallowed characters.',
        code: 'invalid_web_session_url',
      );
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) {
      throw const ValidationException(
        message: 'Web-session handoff URL could not be parsed.',
        code: 'invalid_web_session_url',
      );
    }

    return validateUri(parsed);
  }

  static Uri validateUri(Uri uri) {
    if (uri.scheme.toLowerCase() != expectedScheme) {
      throw const ValidationException(
        message: 'Web-session handoff URL must use HTTPS.',
        code: 'invalid_web_session_scheme',
      );
    }

    if (uri.host.toLowerCase() != expectedHost) {
      throw const ValidationException(
        message: 'Web-session handoff URL host is not permitted.',
        code: 'invalid_web_session_host',
      );
    }

    if (uri.hasPort && uri.port != 443) {
      throw const ValidationException(
        message: 'Web-session handoff URL port is not permitted.',
        code: 'invalid_web_session_port',
      );
    }

    if (uri.userInfo.isNotEmpty || uri.hasFragment) {
      throw const ValidationException(
        message: 'Web-session handoff URL contains disallowed components.',
        code: 'invalid_web_session_components',
      );
    }

    if (uri.path != expectedPath) {
      throw const ValidationException(
        message: 'Web-session handoff URL path is not permitted.',
        code: 'invalid_web_session_path',
      );
    }

    final code = uri.queryParameters['code']?.trim();
    if (code == null || code.isEmpty) {
      throw const ValidationException(
        message: 'Web-session handoff URL is missing the required one-time code.',
        code: 'missing_web_session_code',
      );
    }

    return uri;
  }

  /// Strict origin-pinning guard for in-app WebView portal navigations.
  ///
  /// Permits navigation ONLY to `https://ewarrant.co.tz` (default HTTPS port
  /// 443, no userInfo, no control characters). Blocks HTTP downgrades,
  /// external domains, subdomains, `javascript:`, `file:`, `data:`, and custom
  /// schemes without logging raw URLs or tokens.
  static bool isAllowedPortalNavigationUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return false;
    }
    final trimmed = rawUrl.trim();
    if (trimmed.contains(RegExp(r'[\x00-\x1F\x7F\s\\]'))) {
      return false;
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) {
      return false;
    }
    if (parsed.scheme.toLowerCase() != expectedScheme) {
      return false;
    }
    if (parsed.host.toLowerCase() != expectedHost) {
      return false;
    }
    if (parsed.hasPort && parsed.port != 443) {
      return false;
    }
    if (parsed.userInfo.isNotEmpty) {
      return false;
    }
    return true;
  }
}
