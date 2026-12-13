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
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;
    final name = (json['name'] ?? '').toString();
    return StoreSummary(
      id: id,
      name: name,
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

  factory UserContext.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final rawBusiness = json['business'];
    final rawPerms = json['permissions'];
    final rawStores = json['stores'];
    final rawActiveStore = json['active_store_id'];

    final parsedStores = <StoreSummary>[];
    if (rawStores is List) {
      for (final item in rawStores) {
        if (item is Map) {
          parsedStores.add(StoreSummary.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    const knownKeys = <String>{
      'user',
      'business',
      'permissions',
      'stores',
      'active_store_id',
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
      permissions: rawPerms is List
          ? List<String>.unmodifiable(rawPerms.map((e) => e.toString()))
          : const <String>[],
      stores: List<StoreSummary>.unmodifiable(parsedStores),
      activeStoreId: rawActiveStore is int
          ? rawActiveStore
          : int.tryParse(rawActiveStore?.toString() ?? ''),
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
