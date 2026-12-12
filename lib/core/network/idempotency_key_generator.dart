import 'dart:math';

/// Generates RFC 4122 v4 UUIDs for `Idempotency-Key` headers and 32-hex
/// correlation IDs for request tracing.
class IdempotencyKeyGenerator {
  IdempotencyKeyGenerator({Random? random})
      : _random = random ?? Random.secure();

  final Random _random;

  /// Generates a UUID v4 string (e.g. `3fa85f64-5717-4562-b3fc-2c963f66afa6`).
  String generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    // Version 4 (0100)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    // Variant RFC 4122 (10xx)
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  /// Generates a 32-character lowercase hex request ID matching `ResponseMeta`.
  String generateRequestId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
