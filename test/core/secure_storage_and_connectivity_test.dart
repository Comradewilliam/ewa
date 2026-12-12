import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:ewarrant_mobile/core/errors/app_exception.dart';
import 'package:ewarrant_mobile/core/network/connectivity_monitor.dart';
import 'package:ewarrant_mobile/core/security/secure_storage_service.dart';
import 'package:ewarrant_mobile/features/authentication/domain/auth_models.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFlutterSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = <String, String>{};
  bool throwOnRead = false;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnRead) throw Exception('keystore error');
    return _store[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

class _FakeConnectivityAdapter implements NetworkConnectivityAdapter {
  _FakeConnectivityAdapter(this.initial);

  final List<ConnectivityResult> initial;
  final StreamController<List<ConnectivityResult>> controller =
      StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => initial;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;
}

void main() {
  group('FlutterSecureStorageAdapter', () {
    test('atomically writes, reads, and clears TokenData', () async {
      final fake = _FakeFlutterSecureStorage();
      final adapter = FlutterSecureStorageAdapter(storage: fake);

      expect(await adapter.readTokens(), isNull);

      final tokens1 = TokenData(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.utc(2026, 12, 11, 15, 0),
      );
      final tokens2 = TokenData(
        accessToken: 'access-2',
        refreshToken: 'refresh-2',
        expiresAt: DateTime.utc(2026, 12, 11, 15, 15),
      );

      await Future.wait([
        adapter.replaceTokensAtomically(tokens1),
        adapter.replaceTokensAtomically(tokens2),
      ]);

      final stored = await adapter.readTokens();
      expect(stored?.accessToken, 'access-2');
      expect(stored?.refreshToken, 'refresh-2');

      await adapter.clearTokens();
      expect(await adapter.readTokens(), isNull);
    });

    test('maps storage failure to StorageException', () async {
      final fake = _FakeFlutterSecureStorage()..throwOnRead = true;
      final adapter = FlutterSecureStorageAdapter(storage: fake);

      await expectLater(
        adapter.readTokens,
        throwsA(isA<StorageException>()),
      );
    });

    test('maps corrupt stored token JSON to StorageException', () async {
      final fake = _FakeFlutterSecureStorage();
      await fake.write(key: 'ewarrant_v1_tokens', value: '{not-valid-json');
      final adapter = FlutterSecureStorageAdapter(storage: fake);

      await expectLater(
        adapter.readTokens,
        throwsA(isA<StorageException>()),
      );
    });

    test('serializes readTokens behind pending writes and deletes', () async {
      final fake = _FakeFlutterSecureStorage();
      final adapter = FlutterSecureStorageAdapter(storage: fake);
      final tokens = TokenData(
        accessToken: 'acc-seq',
        refreshToken: 'ref-seq',
        expiresAt: DateTime.utc(2026, 12, 12, 16),
      );

      final writeFuture = adapter.replaceTokensAtomically(tokens);
      final readAfterWrite = adapter.readTokens();
      final clearFuture = adapter.clearTokens();
      final readAfterClear = adapter.readTokens();

      await Future.wait([writeFuture, clearFuture]);
      expect((await readAfterWrite)?.accessToken, 'acc-seq');
      expect(await readAfterClear, isNull);
    });
  });

  group('ConnectivityMonitor', () {
    test('separates network interface state from backend reachability', () async {
      final fakeAdapter = _FakeConnectivityAdapter(
        const <ConnectivityResult>[ConnectivityResult.wifi],
      );
      final monitor = ConnectivityMonitor(adapter: fakeAdapter);
      await monitor.initialize();

      expect(monitor.current.interfaceStatus, NetworkInterfaceStatus.wifi);
      expect(monitor.current.backendStatus, BackendReachabilityStatus.unknown);
      expect(monitor.current.showOfflineWarning, isFalse);

      // Network interface still on Wi-Fi, but API call failed -> unreachable.
      monitor.reportBackendReachability(BackendReachabilityStatus.unreachable);
      expect(monitor.current.interfaceStatus, NetworkInterfaceStatus.wifi);
      expect(monitor.current.showOfflineWarning, isTrue);

      // Interface drops completely.
      fakeAdapter.controller.add(const <ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(monitor.current.interfaceStatus, NetworkInterfaceStatus.none);
      expect(monitor.current.showOfflineWarning, isTrue);

      // Interface returns -> backend reachability resets to unknown until API proves reachable.
      fakeAdapter.controller.add(const <ConnectivityResult>[ConnectivityResult.mobile]);
      await Future<void>.delayed(Duration.zero);
      expect(monitor.current.interfaceStatus, NetworkInterfaceStatus.cellular);
      expect(monitor.current.backendStatus, BackendReachabilityStatus.unknown);

      await monitor.dispose();
      await fakeAdapter.controller.close();
    });
  });
}
