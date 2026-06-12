import 'package:uuid/uuid.dart';

/// UUID Generator utility for creating unique idempotency keys
class UuidGenerator {
  static const Uuid _uuid = Uuid();

  /// Generate a version 4 (random) UUID
  /// Used for idempotency keys in order creation and other operations
  static String generate() {
    return _uuid.v4();
  }

  /// Generate a UUID with a custom namespace
  /// Useful for creating deterministic UUIDs based on input
  static String generateV5(String namespace, String name) {
    return _uuid.v5(namespace, name);
  }
}
