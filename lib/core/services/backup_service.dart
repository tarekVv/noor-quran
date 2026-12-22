import 'dart:convert';

/// Pure-Dart local JSON backup & restore serializer (`noor_backup_v1`).
/// Contains zero network or cloud dependencies.
class BackupService {
  const BackupService._();

  static const String schemaVersion = 'noor_backup_v1';
  static const int maxBackupBytes = 512 * 1024;

  static String encode({
    required Map<String, dynamic> settings,
    required List<Map<String, dynamic>> bookmarks,
    required Map<String, dynamic> khatmah,
    required Map<String, dynamic> tasbih,
  }) {
    final payload = <String, dynamic>{
      'schema': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings,
      'bookmarks': bookmarks,
      'khatmah': khatmah,
      'tasbih': tasbih,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Map<String, dynamic> decode(String rawJson) {
    if (utf8.encode(rawJson).length > maxBackupBytes) {
      throw const FormatException('Backup payload exceeds maximum safe size');
    }
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object');
    }
    if (decoded['schema'] != schemaVersion) {
      throw const FormatException('Unsupported backup schema');
    }
    for (final mapKey in const ['settings', 'khatmah', 'tasbih']) {
      if (decoded.containsKey(mapKey) &&
          decoded[mapKey] != null &&
          decoded[mapKey] is! Map<String, dynamic>) {
        throw FormatException('Invalid "$mapKey" section in backup');
      }
    }
    if (decoded.containsKey('bookmarks') &&
        decoded['bookmarks'] != null &&
        decoded['bookmarks'] is! List) {
      throw const FormatException('Invalid "bookmarks" section in backup');
    }
    return decoded;
  }
}
