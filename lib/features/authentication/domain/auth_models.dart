/// Request payload matching OpenAPI `LoginRequest` schema (`POST /auth/login`).
class LoginRequest {
  const LoginRequest({
    required this.phone,
    required this.password,
    this.deviceId,
    this.platform = 'android',
    this.appVersion,
    this.osVersion,
    this.deviceName,
  });

  final String phone;
  final String password;
  final String? deviceId;
  final String platform;
  final String? appVersion;
  final String? osVersion;
  final String? deviceName;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'phone': phone,
      'password': password,
      if (deviceId != null) 'device_id': deviceId,
      'platform': platform,
      if (appVersion != null) 'app_version': appVersion,
      if (osVersion != null) 'os_version': osVersion,
      if (deviceName != null) 'device_name': deviceName,
    };
  }
}

/// Request payload matching OpenAPI `RefreshRequest` schema (`POST /auth/refresh`).
class RefreshRequest {
  const RefreshRequest({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'refresh_token': refreshToken,
      };
}

/// Token bundle matching OpenAPI `TokenData` schema.
class TokenData {
  const TokenData({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool isExpiredAt(DateTime now, {Duration skew = const Duration(seconds: 30)}) {
    return !now.add(skew).isBefore(expiresAt);
  }

  factory TokenData.fromJson(Map<String, dynamic> json) {
    final accessToken = json['access_token'];
    final refreshToken = json['refresh_token'];
    final expiresRaw = json['expires_at'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        expiresRaw is! String) {
      throw const FormatException('Invalid TokenData payload');
    }
    final parsedExpiresAt = DateTime.tryParse(expiresRaw);
    if (parsedExpiresAt == null) {
      throw const FormatException('Invalid expires_at timestamp in TokenData');
    }
    return TokenData(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: parsedExpiresAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at': expiresAt.toUtc().toIso8601String(),
      };
}

/// Store entry matching OpenAPI `Store` schema (`id`, `name`, plus extensible fields).
class StoreSummary {
  const StoreSummary({
    required this.id,
    required this.name,
    this.extra = const <String, dynamic>{},
  });

  final int id;
  final String name;
  final Map<String, dynamic> extra;

  factory StoreSummary.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! int || rawId <= 0) {
      throw const FormatException('Store.id must be a positive integer.');
    }
    final rawName = json['name'];
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException('Store.name must be a non-empty string.');
    }
    return StoreSummary(
      id: rawId,
      name: rawName.trim(),
      extra: Map<String, dynamic>.unmodifiable(json),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        ...extra,
        'id': id,
        'name': name,
      };
}

/// Authenticated context matching OpenAPI `Context` schema (`GET /me`, `GET /context`).
class UserContext {
  const UserContext({
    this.user = const <String, dynamic>{},
    this.business = const <String, dynamic>{},
    this.permissions = const <String>[],
    this.stores = const <StoreSummary>[],
    this.activeStoreId,
    this.extra = const <String, dynamic>{},
  });

  final Map<String, dynamic> user;
  final Map<String, dynamic> business;
  final List<String> permissions;
  final List<StoreSummary> stores;
  final int? activeStoreId;
  final Map<String, dynamic> extra;

  /// Resolved non-empty business name from `business['name']` (if present).
  String? get businessName {
    final raw = business['name'] ?? business['business_name'];
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  factory UserContext.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    if (rawUser != null && rawUser is! Map) {
      throw const FormatException('Context.user must be an object.');
    }

    final rawBusiness = json['business'];
    if (rawBusiness != null && rawBusiness is! Map) {
      throw const FormatException('Context.business must be an object.');
    }

    final rawPerms = json['permissions'];
    final parsedPermissions = <String>[];
    if (rawPerms != null) {
      if (rawPerms is! List) {
        throw const FormatException('Context.permissions must be a list of strings.');
      }
      for (final item in rawPerms) {
        if (item is! String || item.trim().isEmpty) {
          throw const FormatException(
            'Context.permissions must contain only non-empty strings.',
          );
        }
        parsedPermissions.add(item);
      }
    }

    final rawStores = json['stores'];
    final parsedStores = <StoreSummary>[];
    if (rawStores != null) {
      if (rawStores is! List) {
        throw const FormatException('Context.stores must be a list.');
      }
      for (final item in rawStores) {
        if (item is! Map) {
          throw const FormatException('Context.stores entries must be objects.');
        }
        parsedStores.add(StoreSummary.fromJson(Map<String, dynamic>.from(item)));
      }
    }

    int? resolvedActiveStoreId;
    final rawActiveStoreId = json['active_store_id'];
    if (rawActiveStoreId != null) {
      if (rawActiveStoreId is! int || rawActiveStoreId <= 0) {
        throw const FormatException(
          'Context.active_store_id must be a positive integer or null.',
        );
      }
      resolvedActiveStoreId = rawActiveStoreId;
    } else if (json.containsKey('active_store') &&
        json['active_store'] != null) {
      final rawActiveStore = json['active_store'];
      if (rawActiveStore is int) {
        if (rawActiveStore <= 0) {
          throw const FormatException(
            'Context.active_store must be a positive integer or store object.',
          );
        }
        resolvedActiveStoreId = rawActiveStore;
      } else if (rawActiveStore is Map) {
        final nestedId = rawActiveStore['id'];
        if (nestedId != null) {
          if (nestedId is! int || nestedId <= 0) {
            throw const FormatException(
              'Context.active_store.id must be a positive integer.',
            );
          }
          resolvedActiveStoreId = nestedId;
        }
      } else {
        throw const FormatException(
          'Context.active_store must be a positive integer, store object, or null.',
        );
      }
    }

    const knownKeys = <String>{
      'user',
      'business',
      'permissions',
      'stores',
      'active_store_id',
      'active_store',
      'access_token',
      'refresh_token',
      'expires_at',
    };
    final extraFields = <String, dynamic>{
      for (final entry in json.entries)
        if (!knownKeys.contains(entry.key)) entry.key: entry.value,
    };

    return UserContext(
      user: rawUser is Map
          ? Map<String, dynamic>.unmodifiable(Map<String, dynamic>.from(rawUser))
          : const <String, dynamic>{},
      business: rawBusiness is Map
          ? Map<String, dynamic>.unmodifiable(
              Map<String, dynamic>.from(rawBusiness),
            )
          : const <String, dynamic>{},
      permissions: List<String>.unmodifiable(parsedPermissions),
      stores: List<StoreSummary>.unmodifiable(parsedStores),
      activeStoreId: resolvedActiveStoreId,
      extra: Map<String, dynamic>.unmodifiable(extraFields),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        ...extra,
        'user': user,
        'business': business,
        'permissions': permissions,
        'stores': stores.map((s) => s.toJson()).toList(),
        'active_store_id': activeStoreId,
      };
}

/// Login payload matching OpenAPI `AuthData` (`TokenData` + `Context`).
class AuthData {
  const AuthData({
    required this.tokens,
    required this.context,
  });

  final TokenData tokens;
  final UserContext context;

  factory AuthData.fromJson(Map<String, dynamic> json) {
    return AuthData(
      tokens: TokenData.fromJson(json),
      context: UserContext.fromJson(json),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        ...tokens.toJson(),
        ...context.toJson(),
      };
}
