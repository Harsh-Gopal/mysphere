import 'dart:developer' as developer;

/// Centralized logger for the entire app
class AppLogger {
  static void debug(String message, [dynamic error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: 'MySphere',
      level: 500,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void info(String message, [dynamic error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: 'MySphere',
      level: 800,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void warning(String message, [dynamic error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: 'MySphere',
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: 'MySphere',
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}