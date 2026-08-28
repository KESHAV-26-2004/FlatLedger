import 'package:flutter/foundation.dart';

import 'app_log_writer_stub.dart' if (dart.library.io) 'app_log_writer_io.dart';

class AppLogger {
  static void info(String message) {
    _write('INFO', message);
  }

  static void warning(String message) {
    _write('WARNING', message);
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    _write(
      'ERROR',
      [
        message,
        if (error != null) error.toString(),
        if (stackTrace != null) stackTrace.toString(),
      ].join('\n'),
    );
  }

  static void event(String eventName, Map<String, Object?> fields) {
    final details = fields.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join(', ');
    _write('EVENT', '[$eventName] $details');
  }

  static void _write(String level, String message) {
    final line = '${DateTime.now().toIso8601String()} $level $message';

    if (kDebugMode) {
      debugPrint(line);
    }

    AppLogWriter.append(line);
  }
}
