import 'dart:developer' as developer;

abstract final class AppLogger {
  static const _name = 'InOut';

  static void info(String message) {
    developer.log(message, name: _name, level: 800);
  }

  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    developer.log(
      message,
      name: _name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
