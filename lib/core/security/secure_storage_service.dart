import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/authentication/domain/auth_models.dart';
import '../errors/app_exception.dart';

/// Encrypted credential storage interface supporting atomic token rotation.
abstract class SecureStorageService {
  Future<TokenData?> readTokens();

  /// Replaces access + rotating refresh token atomically as a single serialized write.
  Future<void> replaceTokensAtomically(TokenData tokens);

  Future<void> clearTokens();
}

/// Production adapter backed by [FlutterSecureStorage] (Android EncryptedSharedPreferences/Keystore).
class FlutterSecureStorageAdapter implements SecureStorageService {
  FlutterSecureStorageAdapter({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  static const String _tokensKey = 'ewarrant_v1_tokens';

  final FlutterSecureStorage _storage;
  Future<void> _writeChain = Future<void>.value();

  @override
  Future<TokenData?> readTokens() async {
    try {
      final raw = await _storage.read(key: _tokensKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return TokenData.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      throw const StorageException();
    }
  }

  @override
  Future<void> replaceTokensAtomically(TokenData tokens) {
    return _enqueue(() async {
      try {
        final serialized = jsonEncode(tokens.toJson());
        await _storage.write(key: _tokensKey, value: serialized);
      } catch (_) {
        throw const StorageException();
      }
    });
  }

  @override
  Future<void> clearTokens() {
    return _enqueue(() async {
      try {
        await _storage.delete(key: _tokensKey);
      } catch (_) {
        throw const StorageException();
      }
    });
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final completer = Completer<void>();
    _writeChain = _writeChain.then((_) async {
      try {
        await action();
        completer.complete();
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }
}
