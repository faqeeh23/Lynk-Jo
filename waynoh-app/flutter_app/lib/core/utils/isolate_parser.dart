// lib/core/utils/isolate_parser.dart
import 'dart:isolate';
import 'dart:convert';

/// Heavy JSON parsing in isolates to prevent UI blocking
class IsolateParser {
  /// Parse product list in isolate
  static Future<List<Map<String, dynamic>>> parseProductList(
      String jsonString) async {
    final receivePort = ReceivePort();

    await Isolate.spawn(
      _parseProductListIsolate,
      _IsolateData(receivePort.sendPort, jsonString),
    );

    final result = await receivePort.first as List<Map<String, dynamic>>;
    return result;
  }

  static void _parseProductListIsolate(_IsolateData data) {
    try {
      final decoded = jsonDecode(data.jsonString) as Map<String, dynamic>;
      final products = (decoded['products'] as List?)
              ?.map((e) => e as Map<String, dynamic>)
              .toList() ??
          [];

      data.sendPort.send(products);
    } catch (e) {
      // ignore: avoid_print
      print('[ISOLATE ERROR] Product parsing failed: $e');
      data.sendPort.send(<Map<String, dynamic>>[]);
    }
  }

  /// Parse store list in isolate
  static Future<List<Map<String, dynamic>>> parseStoreList(
      String jsonString) async {
    final receivePort = ReceivePort();

    await Isolate.spawn(
      _parseStoreListIsolate,
      _IsolateData(receivePort.sendPort, jsonString),
    );

    final result = await receivePort.first as List<Map<String, dynamic>>;
    return result;
  }

  static void _parseStoreListIsolate(_IsolateData data) {
    try {
      final decoded = jsonDecode(data.jsonString) as Map<String, dynamic>;
      final stores = (decoded['stores'] as List?)
              ?.map((e) => e as Map<String, dynamic>)
              .toList() ??
          [];

      data.sendPort.send(stores);
    } catch (e) {
      // ignore: avoid_print
      print('[ISOLATE ERROR] Store parsing failed: $e');
      data.sendPort.send(<Map<String, dynamic>>[]);
    }
  }

  /// Parse single product in isolate
  static Future<Map<String, dynamic>?> parseProduct(String jsonString) async {
    final receivePort = ReceivePort();

    await Isolate.spawn(
      _parseProductIsolate,
      _IsolateData(receivePort.sendPort, jsonString),
    );

    final result = await receivePort.first as Map<String, dynamic>?;
    return result;
  }

  static void _parseProductIsolate(_IsolateData data) {
    try {
      final decoded = jsonDecode(data.jsonString) as Map<String, dynamic>;
      final product = decoded['product'] as Map<String, dynamic>?;

      data.sendPort.send(product);
    } catch (e) {
      // ignore: avoid_print
      print('[ISOLATE ERROR] Product parsing failed: $e');
      data.sendPort.send(null);
    }
  }
}

/// Data class for isolate communication
class _IsolateData {
  final SendPort sendPort;
  final String jsonString;

  _IsolateData(this.sendPort, this.jsonString);
}
