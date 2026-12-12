import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Device network interface status reported by `connectivity_plus`.
///
/// Interface availability does NOT guarantee internet access or that the
/// eWarrant backend is reachable.
enum NetworkInterfaceStatus {
  wifi,
  cellular,
  other,
  none;

  bool get hasInterface => this != NetworkInterfaceStatus.none;
}

/// Actual eWarrant API reachability derived from real HTTP/health signals.
enum BackendReachabilityStatus {
  unknown,
  reachable,
  unreachable,
}

/// Combined network state separating local interface status from backend reachability.
class NetworkStatusSnapshot {
  const NetworkStatusSnapshot({
    required this.interfaceStatus,
    required this.backendStatus,
    this.lastUpdatedAt,
  });

  const NetworkStatusSnapshot.initial()
      : interfaceStatus = NetworkInterfaceStatus.other,
        backendStatus = BackendReachabilityStatus.unknown,
        lastUpdatedAt = null;

  final NetworkInterfaceStatus interfaceStatus;
  final BackendReachabilityStatus backendStatus;
  final DateTime? lastUpdatedAt;

  bool get showOfflineWarning =>
      !interfaceStatus.hasInterface ||
      backendStatus == BackendReachabilityStatus.unreachable;

  NetworkStatusSnapshot copyWith({
    NetworkInterfaceStatus? interfaceStatus,
    BackendReachabilityStatus? backendStatus,
    DateTime? lastUpdatedAt,
  }) {
    return NetworkStatusSnapshot(
      interfaceStatus: interfaceStatus ?? this.interfaceStatus,
      backendStatus: backendStatus ?? this.backendStatus,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }
}

/// Abstraction over `connectivity_plus` for testable interface + reachability tracking.
abstract class NetworkConnectivityAdapter {
  Future<List<ConnectivityResult>> checkConnectivity();
  Stream<List<ConnectivityResult>> get onConnectivityChanged;
}

class ConnectivityPlusAdapter implements NetworkConnectivityAdapter {
  ConnectivityPlusAdapter({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() =>
      _connectivity.checkConnectivity();

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _connectivity.onConnectivityChanged;
}

/// Tracks both interface changes and backend reachability updates.
class ConnectivityMonitor {
  ConnectivityMonitor({
    NetworkConnectivityAdapter? adapter,
  }) : _adapter = adapter ?? ConnectivityPlusAdapter();

  final NetworkConnectivityAdapter _adapter;
  final StreamController<NetworkStatusSnapshot> _controller =
      StreamController<NetworkStatusSnapshot>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  NetworkStatusSnapshot _current = const NetworkStatusSnapshot.initial();

  NetworkStatusSnapshot get current => _current;
  Stream<NetworkStatusSnapshot> get stream => _controller.stream;

  Future<void> initialize() async {
    final initial = await _adapter.checkConnectivity();
    _updateInterface(initial);
    await _subscription?.cancel();
    _subscription = _adapter.onConnectivityChanged.listen(_updateInterface);
  }

  /// Records actual backend reachability observed from a real API request or `/health`.
  void reportBackendReachability(BackendReachabilityStatus status) {
    _current = _current.copyWith(
      backendStatus: status,
      lastUpdatedAt: DateTime.now(),
    );
    _controller.add(_current);
  }

  void _updateInterface(List<ConnectivityResult> results) {
    final mapped = mapResults(results);
    // Losing all interfaces implies backend cannot be reached; regaining an
    // interface resets reachability to unknown until an API call confirms it.
    final nextBackend = mapped == NetworkInterfaceStatus.none
        ? BackendReachabilityStatus.unreachable
        : (_current.backendStatus == BackendReachabilityStatus.unreachable
            ? BackendReachabilityStatus.unknown
            : _current.backendStatus);

    _current = _current.copyWith(
      interfaceStatus: mapped,
      backendStatus: nextBackend,
      lastUpdatedAt: DateTime.now(),
    );
    _controller.add(_current);
  }

  static NetworkInterfaceStatus mapResults(List<ConnectivityResult> results) {
    if (results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none)) {
      return NetworkInterfaceStatus.none;
    }
    if (results.contains(ConnectivityResult.wifi)) {
      return NetworkInterfaceStatus.wifi;
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return NetworkInterfaceStatus.cellular;
    }
    return NetworkInterfaceStatus.other;
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
