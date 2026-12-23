import 'dart:io';

class AppLogWriter {
  static const _path = 'output/logs/flatledger.log';

  static void append(String line) {
    try {
      final file = File(_path);
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    } catch (_) {
      // Logging must never break financial operations.
    }
  }
}
